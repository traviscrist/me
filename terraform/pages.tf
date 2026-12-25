resource "cloudflare_dns_record" "verification" {
  count   = var.github_pages_verification == null ? 0 : 1
  zone_id = data.cloudflare_zone.site[local.primary].id
  name    = "_github-pages-challenge-traviscrist.${local.primary}"
  type    = "TXT"
  content = jsonencode(var.github_pages_verification)
  ttl     = 1
}

# https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site
locals {
  pages_addresses = {
    "185.199.108.153"     = "A"
    "185.199.109.153"     = "A"
    "185.199.110.153"     = "A"
    "185.199.111.153"     = "A"
    "2606:50c0:8000::153" = "AAAA"
    "2606:50c0:8001::153" = "AAAA"
    "2606:50c0:8002::153" = "AAAA"
    "2606:50c0:8003::153" = "AAAA"
  }
  pages_enabled = contains(var.site_domains, local.primary)
}

resource "cloudflare_dns_record" "apex" {
  for_each = local.pages_enabled ? local.pages_addresses : {}
  zone_id  = data.cloudflare_zone.site[local.primary].id
  name     = local.primary
  type     = each.value
  content  = each.key
  proxied  = false
  ttl      = 1
}

resource "cloudflare_dns_record" "www" {
  count   = local.pages_enabled ? 1 : 0
  zone_id = data.cloudflare_zone.site[local.primary].id
  name    = "www.${local.primary}"
  type    = "CNAME"
  content = "traviscrist.github.io"
  proxied = false
  ttl     = 1
}
