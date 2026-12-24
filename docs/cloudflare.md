---
type: Guide
title: Publish the site on Cloudflare
summary: Build Hugo and use Terraform to publish the generated files to Workers Static Assets.
read_when:
  - Preparing a release or changing the Cloudflare infrastructure
---

# Publish the site on Cloudflare

[Terraform](../terraform/main.tf) manages the Worker, its `workers.dev` address
and the version serving the site. Each release routes all traffic to that
version. The account must already have a `workers.dev` subdomain.

## Check the build

Use Hugo and Terraform 1.7 or newer. Build from the repository root with an
empty or absent `public/` directory. Hugo can leave old files behind, and
[the Cloudflare provider](https://developers.cloudflare.com/changelog/post/2025-10-09-assets-terraform/)
uploads the contents of that directory.

```sh
./scripts/check-site.sh
terraform -chdir=terraform init
terraform -chdir=terraform fmt -check
terraform -chdir=terraform validate
terraform -chdir=terraform test
```

The tests use a mock provider. They require no Cloudflare credentials.

## Review and publish

Terraform uses local state in `terraform/`. Keep it private and backed up.
For subsequent releases, use the same state. If the Worker already exists
and state is missing, recover the state before planning.

Supply `TF_VAR_account_id` and a scoped `CLOUDFLARE_API_TOKEN` with Workers
Scripts edit access through your local environment. Confirm the account and
Worker name, then review the plan.

```sh
terraform -chdir=terraform plan -out=release.tfplan
```

After deployment approval, keep the build unchanged and run
`terraform -chdir=terraform apply release.tfplan`. Verify the homepage at
the `site_url` output and check that a missing path returns HTTP 404 with
a link home.
