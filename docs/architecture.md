---
type: Architecture
title: Site architecture and performance
summary: Build HTML and Markdown with Hugo, serve them with Cloudflare Workers Static Assets and keep public facts consistent across formats.
read_when:
  - Changing the stack, hosting, DNS, templates or content model
  - Adding scripts, images, fonts or machine-readable outputs
  - Measuring page weight, speed or accessibility
---

# Site architecture and performance

The [product plan](product.md) calls for pages that people can read quickly
and agents can quote accurately. Deliver the complete text, headings and
links in the initial HTML response. Keep the generated site portable enough
to serve from any static host.

## Decisions

| Choice | Why it fits | Tradeoff |
| --- | --- | --- |
| Hugo, Markdown and Git | A single build tool turns plain text and templates into files we can keep and rebuild for years. | Go templates have their own scoping rules. Keep logic small and check the generated pages. |
| Native CSS and HTML | Typography, layout and navigation can work without a client runtime or a separate CSS build. | Reusing a Svelte component would require extra tooling. Revisit that cost for a specific interactive demo. |
| Workers Static Assets | Serve Hugo files and select Markdown at the same URL on request. | Running the Worker before assets counts requests toward [Workers limits](https://developers.cloudflare.com/workers/platform/limits/). |
| Cloudflare and Terraform | Review Worker releases, custom domains and redirects together in Git. | Local state needs a secure backup. Each alias shares one zone-level redirect ruleset. |
| GitHub Actions | Build Hugo and test the Worker and infrastructure on every PR. | Production releases require a separately approved local Terraform apply. |

Hugo’s build speed helps while editing. Visitor speed depends on the bytes
shipped, rendering work and network conditions. Keep the initial site free
of browser JavaScript, third-party scripts, databases and application servers.
If a feature needs JavaScript, load it only on the page that uses it and
preserve a useful HTML version.

## Build and delivery

1. Write public copy in [content](../content/) and render it with
   [Hugo templates](../layouts/). Keep repository guides under `docs/`
   outside the public site.
2. Build into `public/`. The [smoke check](../scripts/check-site.sh) checks
   the HTML homepage, its Markdown equivalent and the custom 404 page.
   Use Hugo-generated links so the site stays portable.
3. The [checks workflow](../.github/workflows/site.yml) exercises the generated
   files and infrastructure. Follow the [Cloudflare guide](cloudflare.md)
   to publish the Worker and its static assets together.

The [Worker](../worker/site.mjs) handles HTTP requests before static assets.
For each page URL ending in `/`, an explicit preference for `text/markdown`
selects that directory’s `index.md`. HTML wins ties and wildcard-only
requests. Both representations send `Vary: Accept`. The HTML advertises the
direct Markdown URL with a `rel="alternate"` link. Keep the Markdown and
HTML sourced from the same content as new sections are added.

Use `content/about.md` for a page, `content/projects/_index.md` for a section
and `content/projects/example.md` for a child page. Set a title in front
matter. Use `draft: true` until the page is ready. The homepage and sections
list their immediate children in both formats. The Worker tests build
temporary examples so test content stays out of the site.

## Domain plan

| Domain | Intended setup |
| --- | --- |
| **traviscrist.com** | Main website at `https://traviscrist.com` |
| **tcrist.com** | Permanent 301 redirect to the main site |
| **travisvcrist.com** | Permanent 301 redirect to the main site |
| **traviscrist.me** | Permanent 301 redirect to the main site |

Hugo uses `https://traviscrist.com/` as the production base URL for canonical
links and the sitemap. Use the same origin for future feeds and structured
data. Cloudflare manages DNS and TLS for the apex and `www` custom domains.
The Worker redirects `www` to the apex. For each alternate domain, proxy
only the apex and `www` through Cloudflare. A [Single Redirect](https://developers.cloudflare.com/fundamentals/manage-domains/redirect-domain/)
preserves the path and query string. Registration, mail and unrelated hosts
stay outside the [site Terraform configuration](../terraform/).

## Discovery

The [HTML template](../layouts/baseof.html) uses the page title and canonical
URL for link previews. Set `description` in front matter to supply both
the search and Open Graph descriptions. Otherwise Hugo uses a short plain
text summary or the title. The 404 page requests no indexing.

[robots.txt](../layouts/robots.txt) allows crawling of the public site and
points to `/sitemap.xml`. The sitemap lists canonical HTML pages. Keep
drafts and private material out of the build.

## Proposed outputs for readers and agents

Keep one source for each public fact. For example, record a project’s title,
dates, role and public links in its front matter. Use those fields on the
homepage, project list and detail page. Keep shared profile data in one
place so a role change reaches every format in a single build.

| Proposed output | Purpose |
| --- | --- |
| Semantic HTML at each canonical URL | Give every reader the full text, descriptive links, author and relevant dates without running scripts. |
| JSON-LD embedded in HTML | Connect the profile to a `Person` using `ProfilePage`. Attribute articles with `BlogPosting` and describe projects with the most accurate applicable type. |
| `/about/index.md` and `/projects/<slug>/index.md` | Offer clean Markdown with the same facts and links as the HTML. Include useful front matter fields and expand shortcodes. |
| `/profile.json` and `/projects/index.json` | Expose a small set of public fields and canonical links for structured lookups. |
| RSS | Help readers follow new writing. |

Start with HTML. Check that a plain HTTP request can reach each page and
follow its links. Compare alternate formats with the visible page for names,
dates, attribution, URLs and omissions. Exclude drafts and internal notes.
Evaluate `llms.txt` or a combined `llms-full.txt` export only
if a retrieval test shows a gap the simpler outputs leave open.

## Proposed performance budgets

Measure the first homepage visit with an empty browser cache. Count the
compressed response bodies requested on initial load, including assets
from other origins. The total budget applies even if each file meets its target.

| Measure | Target |
| --- | --- |
| Initial homepage transfer | Under 120 KB total |
| HTML and CSS | Under 10 KB each |
| Fonts | Under 40 KB combined, using system fonts or self-hosted WOFF2 |
| Portrait, if used | Under 60 KB with explicit dimensions |
| Application JavaScript on content pages | 0 KB |
| Third-party scripts | None |

For a deployed mobile test, aim for Largest Contentful Paint under one
second, zero Cumulative Layout Shift and a Lighthouse performance score of
100. Record the URL, device and network settings and compare the median of
three cold loads. Treat these as goals until measured on the deployed site.
Check keyboard navigation, focus, contrast, zoom and small screens by hand.
