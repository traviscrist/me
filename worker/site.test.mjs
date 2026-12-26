import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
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

test("Hugo pages and sections serve matching HTML and Markdown without drafts", async t => {
  const dir = mkdtempSync(join(tmpdir(), "hugo-test-"));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const content = join(dir, "content");
  const output = join(dir, "output");
  mkdirSync(join(content, "projects"), { recursive: true });
  const pages = [
    ["_index", "Home", "/"],
    ["about", "About", "/about/"],
    ["projects/_index", "Projects", "/projects/"],
    ["projects/demo", "Demo", "/projects/demo/"],
  ];
  for (const [file, title] of pages) {
    writeFileSync(join(content, file + ".md"), `---\ntitle: ${title}\n---\n\n${title} body.\n`);
  }
  writeFileSync(join(content, "projects/draft.md"), "---\ntitle: Unpublished\ndraft: true\n---\n");
  execFileSync("hugo", [
    "--panicOnWarning", "--baseURL", "https://traviscrist.com/",
    "--contentDir", content, "--destination", output,
  ]);

  assert.ok(!existsSync(join(output, "projects/draft")));
  const readOutput = path => readFileSync(join(output, path), "utf8");
  const sitemap = readOutput("sitemap.xml");
  assert.deepEqual(
    Array.from(sitemap.matchAll(/<loc>(.*?)<\/loc>/g), match => match[1]).sort(),
    pages.map(([, , path]) => "https://traviscrist.com" + path).sort(),
  );
  assert.doesNotMatch(readOutput("404.html"), /rel="canonical"/);
  const assets = {
    fetch(request) {
      const path = new URL(request.url).pathname;
      const body = readOutput(path.endsWith("/") ? path + "index.html" : path);
      return new Response(request.method === "HEAD" ? null : body);
    },
  };
  for (const [, title, path] of pages) {
    const html = readOutput(path + "index.html");
    const md = readOutput(path + "index.md");
    const canonical = "https://traviscrist.com" + path;
    assert.ok(html.includes(`rel="canonical" href="${canonical}"`));
    assert.ok(html.includes(`property="og:url" content="${canonical}"`));
    assert.ok(html.includes(`name="description" content="${title} body."`));
    assert.ok(html.includes(`property="og:description" content="${title} body."`));
    assert.ok(html.includes(`<h1>${title}</h1>`));
    assert.ok(html.includes(`type="text/markdown" href="${path}index.md"`));
    assert.ok(md.startsWith(`# ${title}\n`));
    for (const body of [html, md]) {
      assert.ok(body.includes(title + " body."));
      assert.doesNotMatch(body, /Unpublished|draft/);
    }
    for (const [suffix, method] of [["?via=test", "GET"], ["index.md", "GET"], ["", "HEAD"]]) {
      const headers = suffix === "index.md" ? {} : { Accept: "text/markdown" };
      const request = new Request("https://traviscrist.com" + path + suffix, { method, headers });
      const result = await worker.fetch(request, { ASSETS: assets });
      assert.equal(result.headers.get("Content-Type"), "text/markdown; charset=utf-8");
      if (suffix !== "index.md") assert.equal(result.headers.get("Vary"), "Accept");
      assert.equal(await result.text(), method === "HEAD" ? "" : md);
    }
  }
  assert.ok(readOutput("index.html").includes('href="/about/"'));
  assert.ok(readOutput("index.md").includes("[Projects](/projects/)"));
  assert.ok(readOutput("projects/index.html").includes('href="/projects/demo/"'));
  assert.ok(readOutput("projects/index.md").includes("[Demo](/projects/demo/)"));
});
