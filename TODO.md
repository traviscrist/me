# Website work queue

Use the [product plan](docs/product.md) for scope and the
[architecture](docs/architecture.md) for technical decisions and targets.
Remove completed items as the work lands. Git keeps the history.

## 1. Publish the minimal site

- [ ] Confirm the personal Cloudflare account ID with Travis and put it in
      Terraform so local releases only need the scoped token. Confirm the
      account has a `workers.dev` subdomain.
- [ ] Build from a clean output directory and review the Terraform plan for
      the intended account and Worker using the [release guide](docs/cloudflare.md).
- [ ] With deployment approval, publish the name and GitHub link on
      `workers.dev`. Check the homepage, GitHub destination and HTTP 404 on a missing path.
- [ ] Review the [domain plan](docs/architecture.md#domain-plan) and DNS
      changes with Travis. Obtain approval before changing DNS or deploying.
- [ ] Serve the site at `https://traviscrist.com`. Verify HTTPS and check
      that `tcrist.com` and `travisvcrist.com` each return HTTP 301 with
      the main site as the destination.
- [ ] Confirm active registration of `traviscrist.me` before configuring
      or testing its permanent 301 redirect to the main site.

## 2. Introduce Travis and his work

- [ ] Confirm a short introduction, current focus, career dates, public
      profiles and preferred contact route with Travis.
- [ ] Select the first projects. For each, verify Travis’s role, outcomes,
      public links and permission to publish any screenshots or figures.
- [ ] Build the About page and project pages. Reuse the project metadata
      for featured work on the homepage.
- [ ] Publish the first article and add a writing index and RSS feed when
      there is writing to browse.

## 3. Design and accessibility

- [ ] Choose typography, spacing, color and whether to include a portrait.
      Test the design on a short homepage and a long article.
- [ ] Implement responsive styles with native CSS. Check keyboard navigation,
      visible focus, contrast, image alternatives, zoom and narrow screens.
- [ ] Measure a cold page load against the transfer budgets. Optimize images
      and fonts, then verify caching after changing an asset.

## 4. Discovery and verification

- [ ] Configure canonical URLs, sitemap and crawler access. Check that public
      pages load without JavaScript or a bot challenge.
- [ ] Generate JSON-LD, Markdown and JSON from shared public content. Test
      that roles, dates and links agree and drafts stay out of every output.
- [ ] Ask a reader and an AI agent to identify Travis’s contribution to one
      project and cite its page. Investigate any conflicting answers.
- [ ] Measure the deployed homepage on mobile and compare the results with
      the [performance targets](docs/architecture.md#proposed-performance-budgets).
