# Travis Crist

Travis Crist’s personal site, built with Hugo. The first release is a minimal
homepage. The plan covers selected projects, career history and writing.

## Site plan

- [Product](docs/product.md) describes who the site serves and what readers should find.
- [Architecture](docs/architecture.md) explains the stack, performance targets and outputs for AI agents.
- [Work queue](TODO.md) lists the next steps in release order.

## Working on the site

Run `hugo server --renderToMemory` to preview changes without writing local
URLs into `public/`. Run `./scripts/check-site.sh` to build and check the
production pages in `public/`.

See the [Cloudflare guide](docs/cloudflare.md) for the HTTP Markdown
checks, Terraform setup, DNS and release steps.

Run `./scripts/docs-list` with Ruby to list the repository guides and
validate their required metadata.
