mock_provider "cloudflare" {}

variables {
  cloudflare_personal_api_token = "mock"
  staged_aliases                = []
}

override_data {
  target = data.cloudflare_zone.site["traviscrist.com"]
  values = {
    account = { id = "526cd9bd9cf279cbe7e44297327bb2e4" }
    id      = "11111111111111111111111111111111"
    name    = "traviscrist.com"
    status  = "active"
    paused  = false
  }
}

override_data {
  target = data.cloudflare_zone.site["tcrist.com"]
  values = {
    account = { id = "526cd9bd9cf279cbe7e44297327bb2e4" }
    id      = "22222222222222222222222222222222"
    name    = "tcrist.com"
    status  = "active"
    paused  = false
  }
}

override_data {
  target = data.cloudflare_zone.site["travisvcrist.com"]
  values = {
    account = { id = "526cd9bd9cf279cbe7e44297327bb2e4" }
    id      = "33333333333333333333333333333333"
    name    = "travisvcrist.com"
    status  = "active"
    paused  = false
  }
}

override_data {
  target = data.cloudflare_zone.site["traviscrist.me"]
  values = {
    account = { id = "526cd9bd9cf279cbe7e44297327bb2e4" }
    id      = "44444444444444444444444444444444"
    name    = "traviscrist.me"
    status  = "active"
    paused  = false
  }
}

run "unpublished" {
  command = plan
  variables { site_domains = [] }

  assert {
    condition = (
      !cloudflare_worker.site.subdomain.enabled && !cloudflare_worker.site.subdomain.previews_enabled &&
      length(cloudflare_worker_version.site) == 0 &&
      length(cloudflare_ruleset.site_requests) == 0 &&
      length(cloudflare_workers_custom_domain.site) == 0 &&
      length(cloudflare_dns_record.alias) + length(cloudflare_ruleset.redirect) == 0
    )
    error_message = "Setup must not upload a version or route public traffic."
  }
}

run "worker_and_com_aliases" {
  command = plan
  variables { site_domains = ["traviscrist.com", "tcrist.com", "travisvcrist.com"] }

  assert {
    condition = (
      cloudflare_worker_version.site[0].assets.directory == local.public_directory &&
      alltrue([for name in ["404.html", "index.html", "index.md", "robots.txt", "sitemap.xml"] : contains(local.reviewed_files, name)]) &&
      split("\n", trimspace(file("public-files.txt"))) == sort(tolist(local.built_files))
    )
    error_message = "List each Hugo output once in sorted order, including homepage, Markdown, 404 and crawler files."
  }

  assert {
    condition = (
      cloudflare_worker_version.site[0].deploy &&
      cloudflare_worker_version.site[0].assets.config.run_worker_first &&
      cloudflare_worker_version.site[0].assets.config.not_found_handling == "404-page" &&
      cloudflare_worker_version.site[0].bindings[0].name == "ASSETS" &&
      cloudflare_worker_version.site[0].main_module == "site.mjs" &&
      alltrue([for name in ["traviscrist.com", "www.traviscrist.com"] :
        cloudflare_workers_custom_domain.site[name].enabled &&
        !cloudflare_workers_custom_domain.site[name].previews_enabled &&
        cloudflare_workers_custom_domain.site[name].service == "traviscrist-me"
      ])
    )
    error_message = "The Worker should negotiate Markdown before serving Hugo assets on both hostnames."
  }

  assert {
    condition     = length(cloudflare_dns_record.alias) == 4 && !contains(keys(data.cloudflare_zone.site), "traviscrist.me")
    error_message = "An unselected .me zone must not be queried or routed."
  }
}

run "all_redirects" {
  command = plan
  variables {
    site_domains = ["traviscrist.com", "tcrist.com", "travisvcrist.com", "traviscrist.me"]
  }

  assert {
    condition = (
      length(cloudflare_dns_record.alias) == 6 && length(cloudflare_ruleset.redirect) == 3 &&
      alltrue([for host, r in cloudflare_dns_record.alias :
        r.name == host && r.proxied && r.type == "A" && r.content == "192.0.2.1"
      ]) &&
      alltrue([for domain, zone in { "tcrist.com" = "22222222222222222222222222222222", "travisvcrist.com" = "33333333333333333333333333333333", "traviscrist.me" = "44444444444444444444444444444444" } :
        cloudflare_dns_record.alias[domain].zone_id == zone &&
        cloudflare_dns_record.alias["www.${domain}"].zone_id == zone &&
        cloudflare_ruleset.redirect[domain].zone_id == zone
      ])
    )
    error_message = "Only the apex and www of each alias should reach its own Cloudflare redirect."
  }

  assert {
    condition = alltrue([for domain, rs in cloudflare_ruleset.redirect :
      rs.kind == "zone" && rs.phase == "http_request_dynamic_redirect" &&
      length(rs.rules) == 1 && rs.rules[0].action == "redirect" && rs.rules[0].enabled &&
      rs.rules[0].expression == "http.host in {\"${domain}\" \"www.${domain}\"}" &&
      rs.rules[0].action_parameters.from_value.status_code == 301 &&
      rs.rules[0].action_parameters.from_value.preserve_query_string &&
      rs.rules[0].action_parameters.from_value.target_url.expression == "concat(\"https://traviscrist.com\", http.request.uri.path)"
    ])
    error_message = "Each enabled redirect must preserve the path and query on the canonical HTTPS host."
  }
}

run "reject_unrelated_domains" {
  command = plan
  variables { site_domains = ["traviscrist.com", "example.org"] }
  expect_failures = [var.site_domains]
}

run "reject_unready_zone" {
  command = plan
  variables { site_domains = ["traviscrist.com"] }
  override_data {
    target = data.cloudflare_zone.site["traviscrist.com"]
    values = {
      account = { id = "526cd9bd9cf279cbe7e44297327bb2e4" }
      name    = "traviscrist.com"
      status  = "pending"
      paused  = false
    }
  }
  expect_failures = [data.cloudflare_zone.site["traviscrist.com"]]
}

run "primary_only" {
  command = plan
  variables { site_domains = ["traviscrist.com"] }

  assert {
    condition = (
      length(data.cloudflare_zone.site) == 1 &&
      length(cloudflare_worker_version.site) == 1 &&
      length(cloudflare_dns_record.alias) == 0 && length(cloudflare_ruleset.redirect) == 0
    )
    error_message = "The canonical site should be deployable while the aliases are pending."
  }
}

run "reject_alias_without_primary" {
  command = plan
  variables { site_domains = ["tcrist.com"] }
  expect_failures = [var.site_domains]
}

run "reject_wrong_account" {
  command = plan
  variables { site_domains = ["traviscrist.com"] }
  override_data {
    target = data.cloudflare_zone.site["traviscrist.com"]
    values = {
      account = { id = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" }
      name    = "traviscrist.com"
      status  = "active"
      paused  = false
    }
  }
  expect_failures = [data.cloudflare_zone.site["traviscrist.com"]]
}

run "stage_rules_without_traffic" {
  command = plan
  variables {
    site_domains   = []
    staged_aliases = ["tcrist.com", "travisvcrist.com", "traviscrist.me"]
  }

  assert {
    condition = (
      length(cloudflare_ruleset.redirect) == 3 && length(data.cloudflare_zone.site) == 4 &&
      length(cloudflare_worker_version.site) + length(cloudflare_dns_record.alias) + length(cloudflare_workers_custom_domain.site) == 0
    )
    error_message = "Preparing redirects must leave DNS untouched."
  }
}

run "reject_staging_primary" {
  command = plan
  variables {
    site_domains   = []
    staged_aliases = ["traviscrist.com"]
  }
  expect_failures = [var.staged_aliases]
}

run "site_request_rules" {
  command = plan
  variables { site_domains = ["traviscrist.com", "tcrist.com", "travisvcrist.com", "traviscrist.me"] }

  assert {
    condition = (
      length(cloudflare_ruleset.site_requests) == 1 &&
      cloudflare_ruleset.site_requests[0].zone_id == data.cloudflare_zone.site["traviscrist.com"].id &&
      cloudflare_ruleset.site_requests[0].phase == "http_config_settings" &&
      length(cloudflare_ruleset.site_requests[0].rules) == 2 &&
      alltrue([for rule in cloudflare_ruleset.site_requests[0].rules : rule.enabled && rule.action == "set_config"])
    )
    error_message = "Only the main zone should have the two site configuration rules."
  }

  assert {
    condition = (
      cloudflare_ruleset.site_requests[0].rules[0].expression == "http.host in {\"traviscrist.com\" \"www.traviscrist.com\"}" &&
      cloudflare_ruleset.site_requests[0].rules[0].action_parameters.disable_rum &&
      cloudflare_ruleset.site_requests[0].rules[0].action_parameters.bic == null
    )
    error_message = "Disable Web Analytics on the site hosts without changing their default browser check."
  }

  assert {
    condition = (
      cloudflare_ruleset.site_requests[0].rules[1].expression == "http.host in {\"traviscrist.com\" \"www.traviscrist.com\"} and http.request.method in {\"GET\" \"HEAD\"} and starts_with(http.user_agent, \"Python-urllib/\") and not starts_with(http.request.uri.path, \"/cdn-cgi/\")" &&
      cloudflare_ruleset.site_requests[0].rules[1].action_parameters.bic == false
    )
    error_message = "Only urllib reads of public site paths should skip Browser Integrity Check."
  }
}
