---
type: Architecture
title: Site architecture and performance
summary: Build a portable static site with Hugo, serve it on Cloudflare and keep public facts consistent across formats.
read_when:
  - Changing the stack, hosting, templates or content model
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
| Cloudflare Workers Static Assets | Serve files directly and retain control over caching, redirects and future custom domains. | We manage a Cloudflare account and Terraform state. GitHub Pages would have been sufficient for basic static delivery. |
| Terraform in this repository | Review the hosting configuration and the site together. A release uploads the Hugo output directly. | The files used to plan a release must remain unchanged until apply. |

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
   the homepage and the custom 404 page. Extend it as new outputs are added.
3. Use [Terraform](../terraform/main.tf) to publish the directory as static
   assets. The first target is `workers.dev`. A missing path should return
   HTTP 404 and a link home. Follow the [release guide](cloudflare.md) for
   account selection, state and deployment approval.

Revalidate HTML, Markdown and JSON so readers see corrections. Give
fingerprinted CSS, fonts and images long cache lifetimes only when a
changed file gets a new URL.

## Domain plan

| Domain | Intended setup |
| --- | --- |
| **traviscrist.com** | Main website at `https://traviscrist.com` |
| **tcrist.com** | Permanent 301 redirect to the main site |
| **travisvcrist.com** | Permanent 301 redirect to the main site |
| **traviscrist.me** | Permanent 301 redirect after confirming its active registration |

Use `https://traviscrist.com` for canonical links, feeds, the sitemap and
structured data. Keep page URLs stable and redirect old paths when content
moves. Each alternate domain should lead directly to the main site so a
reader or agent can cite a single URL for each page.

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
| Sitemap, robots rules and RSS | Help crawlers find public URLs and readers follow new writing. |

Start with HTML. Check that a plain HTTP request can reach each page and
follow its links. Compare alternate formats with the visible page for names,
dates, attribution, URLs and omissions. Exclude drafts and internal notes.
Evaluate `llms.txt`, a combined `llms-full.txt` export or content negotiation only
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
