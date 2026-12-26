---
type: Guide
title: Prepare and publish the site on Cloudflare
summary: Check Hugo and Markdown requests, prepare Cloudflare DNS and publish a Worker with static assets using local Terraform.
read_when:
  - Building or testing HTML and Markdown responses
  - Changing Workers, DNS or redirects
  - Reviewing a Terraform plan or preparing a release
---

# Prepare and publish the site on Cloudflare

The [site workflow](../.github/workflows/site.yml) checks pull requests
without publishing or accessing Cloudflare. Use local Terraform for the
[domain plan](architecture.md#domain-plan) and approved releases.

## Check locally

Use the workflow’s Hugo version, Node.js 22 or newer and the Terraform
version in [`.terraform-version`](../.terraform-version). From the repository
root, build the production files before running the tests.

```sh
./scripts/check-site.sh https://traviscrist.com/
node --test worker/site.test.mjs
./scripts/check-terraform.sh
```

The Node tests exercise the [Worker](../worker/site.mjs) against Hugo’s
output with a local asset binding. Terraform tests mock Cloudflare. Neither
needs credentials. Use `hugo server --renderToMemory` to keep preview URLs
out of the release directory. Hugo serves `/index.md` directly. To test
content negotiation locally, run the Worker tests.

## Account and state

Create a [personal API token](https://dash.cloudflare.com/profile/api-tokens)
with these [permissions](https://developers.cloudflare.com/fundamentals/api/reference/permissions/).

| Scope | Permissions |
| --- | --- |
| Personal account | Workers Scripts Write |
| All four site zones | Zone Read and DNS Write |
| Primary zone | [Config Rules Edit](https://developers.cloudflare.com/rules/configuration-rules/create-api/) |
| Three alternate zones | Single Redirect Edit |

Export `TF_VAR_cloudflare_personal_api_token` from `~/.secrets`. The token
is sensitive and ephemeral. The [account ID](../terraform/main.tf) is
public configuration. Terraform checks the owner and status of every zone.
Keep local state, backups, plans and `terraform/terraform.tfvars` private.
Use the same checkout or restore the secure state backup before planning.

The [site configuration rules](../terraform/requests.tf) apply to
`traviscrist.com` and `www.traviscrist.com`. They disable Cloudflare Web
Analytics injection and skip Browser Integrity Check for GET and HEAD
requests from Python’s default `urllib` user agent outside `/cdn-cgi/`.
The user agent can be spoofed, so this exception is only for public reads.
The zone-wide browser check stays enabled.

## Prepare without publishing

Confirm the assigned nameservers for each zone and check existing apex,
`www`, wildcard and mail records. Review any existing Single Redirects.
Cloudflare uses one ruleset per zone for that phase. Import existing
resources with all their rules before taking ownership. Also check for
existing Configuration Rules on the primary zone. Terraform manages the
whole `http_config_settings` ruleset there. A plan cannot detect all
unmanaged conflicts.

Use this initial selection in `terraform/terraform.tfvars` for empty zones.

```hcl
site_domains   = []
staged_aliases = ["tcrist.com", "travisvcrist.com", "traviscrist.me"]
```

This prepares an empty Worker with public previews and `workers.dev` off.
Cloudflare requires routing or previews for a custom domain, so Terraform
attaches the [custom domains](https://developers.cloudflare.com/workers/configuration/routing/custom-domains/)
only at release. The alias rules are ready but receive no traffic until
proxied records exist. Rules can affect existing proxied hosts immediately.

## Plan and apply

Compare the build with the [reviewed file list](../terraform/public-files.txt).
Each entry is a path relative to `public/`. Keep one file per line in sorted
order. Include both outputs for every new page and list each CSS file, image
or other asset separately.

```sh
(cd public && find . -type f -print | sed 's|^./||' | LC_ALL=C sort) | diff -u terraform/public-files.txt -
```

Hugo can leave old files behind. Inspect each difference and confirm it
comes from the current source before editing the list in the same PR.
CI checks a fresh build. Terraform stops the release for either extra or
missing files. It also checks for production URLs in the HTML, robots file
and sitemap. Rerun the local checks after updating the list.

After checking the build, review the exact changes. Obtain explicit
approval before applying infrastructure changes and separate approval
before deploying. Keep the files unchanged between plan and apply.

```sh
terraform -chdir=terraform plan -out=release.tfplan
terraform -chdir=terraform apply release.tfplan
terraform -chdir=terraform plan
```

Stop on unexpected changes or deletions. Confirm the follow-up plan is
empty. When the Worker or assets change, expect a replacement of the
[Worker version](../terraform/worker.tf). Terraform creates the new version
first. Review any changes to DNS, domains or rules separately.

## Release and verify

1. Once publication is approved, keep `staged_aliases` and set
   `site_domains = ["traviscrist.com"]`. Review and apply the release.
   It uploads the Worker and Hugo assets and enables the apex and `www`.
2. Verify HTTPS and compare the Markdown response with `public/index.md`.
   Run the live check from the release checkout with Python 3. It compares
   HTML and Markdown with the production build and exercises default
   `urllib` requests without overriding the client’s user agent.
   Expect HTML by default, `Vary: Accept` on both homepage responses, a
   permanent redirect for `www` and HTTP 404 on a missing path.
   Verify that the live sitemap matches the build and that all active
   `robots.txt` directives match. [Cloudflare can prepend comments or rules](https://developers.cloudflare.com/bots/additional-configurations/managed-robots-txt/).
   The live check ignores comments and flags changed directives.

   ```sh
   python3 scripts/check-live.py
   curl -fsSI https://traviscrist.com/
   curl -fsS -H 'Accept: text/markdown' https://traviscrist.com/ | diff - public/index.md
   curl -sSI https://www.traviscrist.com/
   curl -sSI https://traviscrist.com/missing/
   ```

3. After the primary site works, enable approved aliases by including them
   in `site_domains`. Keep the primary and all live aliases in the set.
   Removing a live domain can disable routing or plan deletion. The full
   selection is

   ```hcl
   site_domains = ["traviscrist.com", "tcrist.com", "travisvcrist.com", "traviscrist.me"]
   ```

   Review the plan for six proxied records. Verify HTTP and HTTPS on each
   apex and `www`. For example, `https://www.tcrist.com/index.md?ref=test`
   should return HTTP 301 to `https://traviscrist.com/index.md?ref=test`.
