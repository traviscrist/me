---
type: Guide
title: Publish the site on GitHub Pages
summary: Check Hugo, release on GitHub Pages and manage Cloudflare site DNS and redirects with Terraform.
read_when:
  - Preparing a release or changing the Pages workflow
  - Moving the site from the project URL to a custom domain
  - Reviewing Terraform, Cloudflare DNS or permanent redirects
---

# Publish the site on GitHub Pages

The [Pages workflow](../.github/workflows/pages.yml) checks pull requests
without publishing. Releases use the repository’s built-in GitHub token.
Only a manual run from `main` can reach the deploy job.

## Check locally

Use the Hugo version pinned in the workflow. Run both builds from the
repository root to check links at a domain root and under the project path.

```sh
./scripts/check-site.sh
./scripts/check-site.sh https://traviscrist.github.io/me/
```

Check the generated `public/404.html`. Its home link should be `/` after
the first build and `/me/` after the second. For an interactive preview,
run `hugo server` and open the local URL it prints.

## Release

1. After the workflow lands on `main` and publication is approved, open
   [Settings → Pages](https://github.com/traviscrist/me/settings/pages).
   Choose **GitHub Actions** as the source for the first release.
2. Check the commit on `main`. In [Actions](https://github.com/traviscrist/me/actions),
   select **GitHub Pages**, choose **Run workflow** and select `main`.
3. Check the run’s commit and deployment URL. Open the homepage and GitHub
   link. Follow the HTML alternate link to `index.md` and compare the title
   and profile link. Request a missing path and confirm HTTP 404 and the
   link back home.

## Cloudflare DNS

[Terraform](../terraform/) manages the [site domains](architecture.md#domain-plan)
in existing Cloudflare zones. The registrar controls nameserver delegation.
Check the assigned pair for **each** zone, including any DNSSEC settings,
and confirm mail and unrelated records are intact. Wait for the zone to be
active and answering public DNS queries before adding it to the plan.

Use the Terraform version in [`.terraform-version`](../.terraform-version).
From the repository root, initialize the locked provider and run the checks.
The tests use a mock provider and need no account credentials.

```sh
terraform -chdir=terraform init -lockfile=readonly
terraform -chdir=terraform fmt -check -recursive
terraform -chdir=terraform validate
terraform -chdir=terraform test
```

### Plan locally

Scope a [personal API token](https://dash.cloudflare.com/profile/api-tokens)
to the site zones. Start from scratch with a Zone policy for all four
domains granting [Zone Read and DNS Write](https://developers.cloudflare.com/fundamentals/api/reference/permissions/).
Add a second Zone policy granting
[Single Redirect Edit](https://developers.cloudflare.com/rules/url-forwarding/single-redirects/create-api/)
for the aliases. Export `TF_VAR_cloudflare_personal_api_token` from
`~/.secrets`. [Terraform](../terraform/main.tf) scopes each lookup to the personal
account ID and verifies the returned zone belongs to that account. The ID
is public configuration. The token stays out of state and GitHub Actions.

Use the same checkout for changes and keep a secure backup of local
`terraform/terraform.tfstate`. Restore existing state before working from a
new checkout. Keep state, plans and `terraform/terraform.tfvars` out of Git.

To prepare redirect rules before Pages is ready, first confirm ownership
of each alias and check for existing rules and proxied records. Rules take
effect immediately on proxied traffic. For empty zones, use the following
in `terraform/terraform.tfvars` and follow the plan and approval steps below.
This creates only the rules. Keep `staged_aliases` in the file until those
aliases are in `site_domains` so Terraform retains the rules throughout.

```hcl
site_domains   = []
staged_aliases = ["tcrist.com", "travisvcrist.com", "traviscrist.me"]
```

1. Start [domain verification](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/verifying-your-custom-domain-for-github-pages)
   for `traviscrist.com` in GitHub account settings. Put the public challenge
   value into the ignored `terraform/terraform.tfvars` file.

   ```hcl
   site_domains              = []
   github_pages_verification = "replace-with-the-GitHub-TXT-value"
   ```

2. Run `terraform -chdir=terraform plan` before each change. Compare the
   plan with existing apex, `www`, verification records and Single Redirects.
   Terraform cannot see unmanaged conflicts in the plan. Import matching
   resources first. Each alias has one shared Single Redirects ruleset.
   If one exists, model **all** its rules before importing it. Stop on
   unexpected changes or deletions.
3. Get explicit approval for each DNS change before running
   `terraform -chdir=terraform apply`. Confirm the displayed plan matches
   the review. Verification should publish only the TXT record. Complete
   verification in GitHub and keep the TXT value in the file.
4. After the initial Pages release, configure
   [the custom domain](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site)
   as `traviscrist.com` in Pages settings **before** pointing DNS at GitHub.
   Set `site_domains = ["traviscrist.com"]` and repeat the plan and approval
   steps. Expect four A records, four AAAA records and one `www` CNAME,
   all DNS-only. Enable HTTPS enforcement when the certificate is ready.
   Repeat the approved release with the new base URL and verify the home
   link resolves to `/` and `www` redirects to the apex.
5. Once the primary site works, add each ready alias to the existing set.
   Keep previously managed domains in the list. Removing one plans deletion.
   Confirm registration and control of `traviscrist.me` before including it.
   The complete selection is

   ```hcl
   site_domains = ["traviscrist.com", "tcrist.com", "travisvcrist.com", "traviscrist.me"]
   ```

   Review each alias for two proxied A records and one redirect ruleset.
   Check Cloudflare certificate coverage for both names. Test HTTP and HTTPS
   on the apex and `www` with a path and query. For example,
   `curl -sSI 'https://www.tcrist.com/index.md?ref=test'` should return
   HTTP 301 with `Location: https://traviscrist.com/index.md?ref=test`.
