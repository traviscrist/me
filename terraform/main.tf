variable "account_id" {
  description = "Cloudflare account that owns the site's workers.dev subdomain."
  type        = string
}

resource "cloudflare_worker" "site" {
  account_id = var.account_id
  name       = "traviscrist-me"

  subdomain = {
    enabled          = true
    previews_enabled = false
  }
}

resource "cloudflare_worker_version" "site" {
  account_id         = var.account_id
  worker_id          = cloudflare_worker.site.id
  compatibility_date = "2026-12-01"
  deploy             = true

  assets = {
    directory = "${path.module}/../public"
    config = {
      not_found_handling = "404-page"
    }
  }

  lifecycle {
    precondition {
      condition     = alltrue([for page in ["index.html", "404.html"] : fileexists("${path.module}/../public/${page}")])
      error_message = "Build and check the Hugo site before planning a release."
    }
  }
}

output "site_url" {
  value = cloudflare_worker.site.subdomain.url
}
