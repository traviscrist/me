// Ordinary browser requests and wildcards get HTML. Only an explicit
// Markdown preference opts into Hugo's alternate representation.
function prefersMarkdown(accept) {
  const weights = new Map();
  for (const item of accept.toLowerCase().split(",")) {
    const [type, ...params] = item.split(";").map(part => part.trim());
    const q = params.find(param => /^q\s*=/.test(param));
    const weight = q ? Number(q.split("=")[1]) : 1;
    if (weight >= 0 && weight <= 1) {
      weights.set(type, Math.max(weights.get(type) ?? 0, weight));
    }
  }
  // The most specific match sets HTML's weight, including an explicit zero.
  const html = weights.get("text/html") ?? weights.get("text/*") ?? weights.get("*/*") ?? 0;
  return (weights.get("text/markdown") ?? 0) > html;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.hostname === "www.traviscrist.com" || url.protocol === "http:") {
      url.protocol = "https:";
      url.host = "traviscrist.com";
      url.port = "";
      return Response.redirect(url.href, 301);
    }

    const page = url.pathname.endsWith("/");
    if (!["GET", "HEAD"].includes(request.method) || (!page && !url.pathname.endsWith("/index.md"))) {
      return env.ASSETS.fetch(request);
    }

    if (page && prefersMarkdown(request.headers.get("Accept") || "")) {
      url.pathname += "index.md";
    }
    const asset = await env.ASSETS.fetch(new Request(url, request));
    const response = new Response(asset.body, asset);
    if (page) response.headers.append("Vary", "Accept");
    if (url.pathname.endsWith("/index.md") && asset.ok) {
      response.headers.set("Content-Type", "text/markdown; charset=utf-8");
    }
    return response;
  },
};
