# Agent instructions

## Start with the task

- Check `git status --short --branch` before edits. Preserve unrelated work and staging.
- Run `./scripts/docs-list` once and read the relevant guides, source, callers and tests.
- Use the [product plan](docs/product.md) for audience and content decisions, the
  [architecture](docs/architecture.md) for technical decisions and the
  [work queue](TODO.md) for unfinished work.
- Keep the site static. Prefer Hugo templates, Markdown, HTML and CSS. Add dependencies
  or browser JavaScript only for a concrete requirement.
- Treat the repository and all generated files in `public/` as public. Keep credentials
  and local environment files out of Git and the site.

## Documentation

Use [Open Knowledge Format v0.2](https://github.com/GoogleCloudPlatform/open-knowledge-format/blob/main/SPEC.md)
for every concept under `docs/`. Keep one home per topic and link to related guides with
relative paths. Root entry points and Hugo content keep their native formats.

- Start each concept with YAML front matter containing a nonempty string `type`.
  Also require `title`, a one-line `summary` and a nonempty list of `read_when` hints.
- Describe durable behavior and update the existing guide when it changes. Keep history
  in Git. Reserve `index.md` and `log.md` for their special OKF structures.
- When recording provenance, pair stable source IDs and links with claim footnotes.
  Never invent verification or freshness dates.
- Keep Markdown below 500 lines and code or configuration below 400 lines per file.

## Verification and publication

- Add regression coverage for changed behavior. Run `./scripts/check-site.sh` and
  inspect affected pages. For hosting changes, run the local checks in the
  [GitHub Pages guide](docs/github-pages.md) at both the domain root and the project path.
- Before publishing, rerun `./scripts/docs-list` after documentation changes. Check
  links, privacy, the final diff, `git diff --check` and status. Report checks and blockers.
- For approved PRs, use Conventional Commits and explicit paths. Stack dependent work
  on the parent branch and explain the dependency with a link to its PR. Check CI on
  each final head. Never merge, enable auto-merge or bypass review gates.
- For Terraform changes, run the [Terraform checks](docs/github-pages.md#cloudflare-dns).
  Use only the personal Cloudflare token for an authenticated plan.
- Deployments and DNS changes require separate approval. Never run the manual
  Pages deployment as a validation step.
