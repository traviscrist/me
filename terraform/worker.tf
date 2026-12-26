locals {
  public_directory = "${path.module}/../public"
  built_files      = fileset(local.public_directory, "**")
  reviewed_files   = toset(split("\n", trimspace(file("${path.module}/public-files.txt"))))
}

resource "cloudflare_worker" "site" {
  account_id = local.account_id
  name       = "traviscrist-me"

  subdomain = {
    enabled          = false
    previews_enabled = false
  }
}

resource "cloudflare_worker_version" "site" {
  count              = local.live ? 1 : 0
  account_id         = local.account_id
  worker_id          = cloudflare_worker.site.id
  compatibility_date = "2026-12-01"
  deploy             = true
  main_module        = "site.mjs"
  modules = [{
    name         = "site.mjs"
    content_type = "application/javascript+module"
    content_file = "${path.module}/../worker/site.mjs"
  }]

  bindings = [{ name = "ASSETS", type = "assets" }]
  assets = {
    directory = local.public_directory
    config = {
      not_found_handling = "404-page"
      run_worker_first   = true
    }
  }

  lifecycle {
    create_before_destroy = true

    # A disk-backed Hugo preview can overwrite a release with localhost URLs.
    precondition {
      condition = (
        alltrue([for path in fileset(local.public_directory, "**/index.html") :
          strcontains(file("${local.public_directory}/${path}"), "rel=\"canonical\" href=\"https://${local.primary}/")
        ]) &&
        strcontains(try(file("${local.public_directory}/robots.txt"), ""), "Sitemap: https://${local.primary}/sitemap.xml") &&
        strcontains(try(file("${local.public_directory}/sitemap.xml"), ""), "<loc>https://${local.primary}/</loc>")
      )
      error_message = "Rebuild with ./scripts/check-site.sh before publishing. Check canonical URLs, robots.txt and the sitemap."
    }

    precondition {
      condition = local.built_files == local.reviewed_files
      error_message = format(
        "Review public-files.txt. Unexpected files: %s. Missing files: %s.",
        jsonencode(setsubtract(local.built_files, local.reviewed_files)),
        jsonencode(setsubtract(local.reviewed_files, local.built_files)),
      )
    }
  }
}

# Cloudflare requires live routing or previews when attaching a custom domain.
resource "cloudflare_workers_custom_domain" "site" {
  for_each         = local.live ? toset([local.primary, "www.${local.primary}"]) : toset([])
  account_id       = local.account_id
  hostname         = each.key
  zone_id          = data.cloudflare_zone.site[local.primary].id
  service          = cloudflare_worker.site.name
  enabled          = true
  previews_enabled = false

  depends_on = [cloudflare_worker_version.site]
}
