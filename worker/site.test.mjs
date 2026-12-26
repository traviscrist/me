import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import worker from "./site.mjs";

const read = name => readFileSync(new URL("../public/" + name, import.meta.url), "utf8");
const html = read("index.html");
const markdown = read("index.md");
const missing = read("404.html");

const ASSETS = {
  fetch(request) {
    const path = new URL(request.url).pathname;
    const content = { "/": html, "/index.md": markdown }[path];
    return new Response(request.method === "HEAD" ? null : content ?? missing, {
      status: content ? 200 : 404,
      headers: { "Content-Type": "text/html", Vary: "Accept-Encoding" },
    });
  },
};

function get(path, accept, method = "GET") {
  const headers = accept ? { Accept: accept } : {};
  return worker.fetch(new Request(new URL(path, "https://traviscrist.com"), { method, headers }), { ASSETS });
}

test("direct GET serves the generated Markdown and varies on Accept", async () => {
  for (const accept of ["text/markdown", "Text/Markdown; charset=utf-8, */*;q=0.1", "text/html;q=0.4, text/markdown"]) {
    const response = await get("/?ref=test", accept);
    assert.equal(response.status, 200);
    assert.equal(response.headers.get("Content-Type"), "text/markdown; charset=utf-8");
    assert.equal(response.headers.get("Vary"), "Accept-Encoding, Accept");
    assert.equal(await response.text(), markdown);
  }
});

test("default, wildcard, excluded Markdown and HTML preferences serve HTML", async () => {
  for (const accept of [null, "*/*", "text/markdown;q=0", "text/html, text/markdown;q=0.2", "text/html, text/markdown"]) {
    const response = await get("/", accept);
    assert.match(response.headers.get("Vary"), /\bAccept$/);
    assert.equal(await response.text(), html);
  }
});

test("wildcards supply HTML weights unless a more specific range overrides them", async () => {
  for (const [accept, expected] of [
    ["text/markdown;q=0.2, */*;q=1", html],
    ["text/*;q=0.8, text/markdown;q=0.2", html],
    ["text/markdown, */*", html],
    ["text/markdown;q=0.4, text/*;q=0.2, */*", markdown],
    ["text/html;q=0, */*, text/markdown;q=0.3", markdown],
    ["text/markdown;q=0, text/*", html],
  ]) {
    assert.equal(await (await get("/", accept)).text(), expected, accept);
  }
});

test("HEAD and direct Markdown links get the Markdown media type", async () => {
  const head = await get("/", "text/markdown", "HEAD");
  assert.equal(head.headers.get("Content-Type"), "text/markdown; charset=utf-8");
  assert.equal(await head.text(), "");
  const direct = await get("/index.md");
  assert.equal(direct.headers.get("Content-Type"), head.headers.get("Content-Type"));
  assert.equal(await direct.text(), markdown);
});

test("missing pages keep the HTML 404", async () => {
  const response = await get("/missing/", "text/markdown");
  assert.equal(response.status, 404);
  assert.equal(await response.text(), missing);
});

test("www and HTTP redirect once to the HTTPS apex with path and query", async () => {
  for (const origin of ["http://traviscrist.com", "https://www.traviscrist.com", "http://www.traviscrist.com"]) {
    const response = await get(origin + "/a%20b?x=1&y=2");
    assert.equal(response.status, 301);
    assert.equal(response.headers.get("Location"), "https://traviscrist.com/a%20b?x=1&y=2");
  }
});
