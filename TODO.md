# Website work queue

Use the [product plan](docs/product.md) for scope and the
[architecture](docs/architecture.md) for technical decisions and targets.
Remove completed items as the work lands. Git keeps the history.

## 1. Publish the minimal site

- [ ] After approval, select GitHub Actions as the Pages source and publish
      the reviewed main revision using the [release guide](docs/github-pages.md).
- [ ] Check the homepage at `https://traviscrist.github.io/me/`, the Markdown
      alternate, GitHub destination and HTTP 404 on a missing path.
- [ ] Confirm each zone’s assigned nameservers and review the
      [Terraform plan](docs/github-pages.md#cloudflare-dns) with Travis.
      Obtain approval before changing DNS or deploying.
- [ ] Serve the site at `https://traviscrist.com`. Verify HTTPS and check
      that `tcrist.com` and `travisvcrist.com` each return HTTP 301 with
      the main site as the destination.
- [ ] Confirm registration and account access for `traviscrist.me` before
      configuring or testing its permanent 301 redirect to the main site.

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
- [ ] Extend Markdown alternates to new pages. Generate JSON-LD and JSON
      from shared public content. Test that roles, dates and links agree
      and drafts stay out of every output.
- [ ] Ask a reader and an AI agent to identify Travis’s contribution to one
      project and cite its page. Investigate any conflicting answers.
- [ ] Measure the deployed homepage on mobile and compare the results with
      the [performance targets](docs/architecture.md#proposed-performance-budgets).
