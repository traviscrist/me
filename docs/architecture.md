---
type: Architecture
title: Site architecture and performance
summary: Build HTML and Markdown with Hugo, serve them on GitHub Pages and keep public facts consistent across formats.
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
| GitHub Pages | Host the static build alongside the source. | Pages controls cache headers. Use separate Markdown URLs. |
| Cloudflare and Terraform | Review site DNS and permanent redirects in Git. | Redirects require proxied DNS and a zone-level ruleset for each alias. |
| GitHub Actions | Review the workflow in Git and check each PR without granting the build permission to publish. | Publishing requires an approved manual run on main. |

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
   Use Hugo-generated links so both `/me/` and `/` work.
3. The [Pages workflow](../.github/workflows/pages.yml) reads the configured
   URL for releases and publishes the checked directory. The first target
   is `https://traviscrist.github.io/me/`. Follow the
   [release guide](github-pages.md) for publication and domain setup.

The homepage advertises its `index.md` file with a `rel="alternate"` link.
Readers and agents can fetch that URL directly without content negotiation.
Extend this pattern to new sections. Fingerprint assets when they change so
returning visitors pick up new versions under the host’s caching policy.

## Domain plan

| Domain | Intended setup |
| --- | --- |
| **traviscrist.com** | Main website at `https://traviscrist.com` |
| **tcrist.com** | Permanent 301 redirect to the main site |
| **travisvcrist.com** | Permanent 301 redirect to the main site |
| **traviscrist.me** | Permanent 301 redirect after confirming its active registration |

Once the custom domain is live, use `https://traviscrist.com` for canonical
links, feeds, the sitemap and structured data. Use DNS-only records for the apex and
`www` so Pages terminates HTTPS and redirects `www` to the apex. For each
alternate domain, proxy only its apex and `www` through Cloudflare. A
[Single Redirect](https://developers.cloudflare.com/fundamentals/manage-domains/redirect-domain/)
preserves the path and query string. Keep registration, mail and unrelated
hosts outside the [site Terraform configuration](../terraform/). Follow the
[rollout steps](github-pages.md#cloudflare-dns) for each zone.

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
