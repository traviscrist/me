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
    directory = "${path.module}/../public"
    config = {
      not_found_handling = "404-page"
      run_worker_first   = true
    }
  }

  lifecycle {
    precondition {
      condition = fileset("${path.module}/../public", "**") == toset([
        "index.html", "index.md", "404.html"
      ])
      error_message = "Check the Hugo build and review any changes to the public file list before publishing."
    }
  }
}

# Reserve both names without routing requests until the first approved release.
resource "cloudflare_workers_custom_domain" "site" {
  for_each         = toset([local.primary, "www.${local.primary}"])
  account_id       = local.account_id
  hostname         = each.key
  zone_id          = data.cloudflare_zone.site[local.primary].id
  service          = cloudflare_worker.site.name
  enabled          = local.live
  previews_enabled = false

  depends_on = [cloudflare_worker_version.site]
}
