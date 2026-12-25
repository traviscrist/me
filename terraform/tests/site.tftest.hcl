mock_provider "cloudflare" {}

variables {
  cloudflare_personal_api_token = "mock"
  staged_aliases                = []
  github_pages_verification     = "challenge"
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

run "verify_before_routing" {
  command = plan
  variables { site_domains = [] }

  assert {
    condition = (
      cloudflare_dns_record.verification[0].zone_id == "11111111111111111111111111111111" &&
      cloudflare_dns_record.verification[0].type == "TXT" &&
      cloudflare_dns_record.verification[0].name == "_github-pages-challenge-traviscrist.traviscrist.com" &&
      cloudflare_dns_record.verification[0].content == "\"challenge\"" &&
      length(cloudflare_dns_record.apex) + length(cloudflare_dns_record.www) + length(cloudflare_dns_record.alias) + length(cloudflare_ruleset.redirect) == 0
    )
    error_message = "Verification should publish only the GitHub challenge TXT record."
  }
}

run "pages_and_com_aliases" {
  command = plan
  variables { site_domains = ["traviscrist.com", "tcrist.com", "travisvcrist.com"] }

  assert {
    condition = (
      length(cloudflare_dns_record.apex) == 8 &&
      alltrue([for r in cloudflare_dns_record.apex : r.zone_id == "11111111111111111111111111111111" && r.name == "traviscrist.com" && !r.proxied]) &&
      toset([for r in cloudflare_dns_record.apex : r.content if r.type == "A"]) == toset([for i in range(108, 112) : "185.199.${i}.153"]) &&
      toset([for r in cloudflare_dns_record.apex : r.content if r.type == "AAAA"]) == toset([for i in range(4) : "2606:50c0:800${i}::153"]) &&
      cloudflare_dns_record.www[0].name == "www.traviscrist.com" &&
      cloudflare_dns_record.www[0].type == "CNAME" &&
      cloudflare_dns_record.www[0].content == "traviscrist.github.io" &&
      !cloudflare_dns_record.www[0].proxied
    )
    error_message = "Pages needs its eight DNS-only apex addresses and the account CNAME."
  }

  assert {
    condition     = length(cloudflare_dns_record.alias) == 4 && !contains(keys(data.cloudflare_zone.site), "traviscrist.me")
    error_message = "An unselected .me zone must not be queried or routed."
  }
}

run "all_redirects" {
  command = plan
  variables {
    site_domains              = ["traviscrist.com", "tcrist.com", "travisvcrist.com", "traviscrist.me"]
    github_pages_verification = null
  }

  assert {
    condition = (
      length(cloudflare_dns_record.verification) == 0 &&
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
      length(cloudflare_dns_record.verification) == 1 &&
      length(cloudflare_dns_record.apex) == 8 && length(cloudflare_dns_record.www) == 1 &&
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
    site_domains              = []
    staged_aliases            = ["tcrist.com", "travisvcrist.com", "traviscrist.me"]
    github_pages_verification = null
  }

  assert {
    condition = (
      length(cloudflare_ruleset.redirect) == 3 && length(data.cloudflare_zone.site) == 3 &&
      length(cloudflare_dns_record.verification) + length(cloudflare_dns_record.apex) +
      length(cloudflare_dns_record.www) + length(cloudflare_dns_record.alias) == 0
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
