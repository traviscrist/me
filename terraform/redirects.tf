# Cloudflare has one Single Redirects entry point per zone.
resource "cloudflare_ruleset" "redirect" {
  for_each = setunion(local.aliases, var.staged_aliases)
  zone_id  = data.cloudflare_zone.site[each.key].id
  name     = "Redirect ${each.key} to ${local.primary}"
  kind     = "zone"
  phase    = "http_request_dynamic_redirect"

  rules = [{
    ref        = "redirect_to_primary"
    expression = "http.host in {\"${each.key}\" \"www.${each.key}\"}"
    action     = "redirect"
    enabled    = true
    action_parameters = {
      from_value = {
        status_code           = 301
        preserve_query_string = true
        target_url = {
          expression = "concat(\"https://${local.primary}\", http.request.uri.path)"
        }
      }
    }
  }]
}

# Cloudflare intercepts requests before they reach this reserved address.
# https://developers.cloudflare.com/fundamentals/manage-domains/redirect-domain/
resource "cloudflare_dns_record" "alias" {
  for_each = merge([for domain in local.aliases : {
    (domain)        = domain
    "www.${domain}" = domain
  }]...)

  zone_id = data.cloudflare_zone.site[each.value].id
  name    = each.key
  type    = "A"
  content = "192.0.2.1"
  proxied = true
  ttl     = 1

  depends_on = [cloudflare_ruleset.redirect, cloudflare_workers_custom_domain.site]
}
