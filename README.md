# Travis Crist

Travis Crist’s personal site, built with Hugo. The first release is a minimal
homepage. The plan covers selected projects, career history and writing.

## Site plan

- [Product](docs/product.md) describes who the site serves and what readers should find.
- [Architecture](docs/architecture.md) explains the stack, performance targets and outputs for AI agents.
- [Work queue](TODO.md) lists the next steps in release order.

## Working on the site

Run `hugo server` to preview changes and `./scripts/check-site.sh` to build
and check the generated pages in `public/`.

See the [GitHub Pages guide](docs/github-pages.md) for checks at the
project URL, manual releases and [Cloudflare DNS with Terraform](docs/github-pages.md#cloudflare-dns).

Run `./scripts/docs-list` with Ruby to list the repository guides and
validate their required metadata.
