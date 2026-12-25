locals {
  site_host_match = "http.host in {\"${local.primary}\" \"www.${local.primary}\"}"
}

# Cloudflare applies these settings outside the Worker, including on HTML errors.
resource "cloudflare_ruleset" "site_requests" {
  count   = local.live ? 1 : 0
  zone_id = data.cloudflare_zone.site[local.primary].id
  name    = "Public site requests"
  kind    = "zone"
  phase   = "http_config_settings"

  rules = [
    {
      ref               = "disable_site_analytics"
      description       = "Keep Cloudflare Web Analytics out of Hugo HTML"
      expression        = local.site_host_match
      action            = "set_config"
      action_parameters = { disable_rum = true }
      enabled           = true
    },
    {
      ref         = "allow_urllib_reads"
      description = "Allow default Python urllib clients to read the public site"
      expression = join(" and ", [
        local.site_host_match,
        "http.request.method in {\"GET\" \"HEAD\"}",
        "starts_with(http.user_agent, \"Python-urllib/\")",
        "not starts_with(http.request.uri.path, \"/cdn-cgi/\")",
      ])
      action            = "set_config"
      action_parameters = { bic = false }
      enabled           = true
    },
  ]
}
