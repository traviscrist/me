---
type: Guide
title: Publish the site on GitHub Pages
summary: Check Hugo at both URL paths and manually publish a reviewed main revision using GitHub Actions.
read_when:
  - Preparing a release or changing the Pages workflow
  - Moving the site from the project URL to a custom domain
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

## Custom domain

Keep the current registrar and DNS provider. Obtain separate approval for
domain and DNS changes. Follow GitHub’s [domain verification](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/verifying-your-custom-domain-for-github-pages)
and [custom domain instructions](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site).
Set `traviscrist.com` in Pages settings before pointing the apex and `www`
records at GitHub. Enable HTTPS enforcement when the certificate is ready.

Run an approved release again so Hugo uses the new base URL. Verify the
home link now resolves to `/`. Configure permanent redirects for separate
domains with their forwarding providers and check each HTTPS destination.
