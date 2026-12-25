variable "cloudflare_personal_api_token" {
  description = "Personal Cloudflare token scoped to the site zones."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = trimspace(var.cloudflare_personal_api_token) != ""
    error_message = "Set TF_VAR_cloudflare_personal_api_token before running Terraform."
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_personal_api_token
}

variable "site_domains" {
  description = "Domains ready to serve traffic. An empty set keeps the Worker unpublished."
  type        = set(string)
  nullable    = false

  validation {
    condition = length(var.site_domains) == 0 || (
      contains(var.site_domains, local.primary) &&
      length(setsubtract(var.site_domains, setunion([local.primary], local.allowed_aliases))) == 0
    )
    error_message = "Select traviscrist.com before adding aliases and use only domains from the site plan."
  }
}

variable "staged_aliases" {
  description = "Prepare redirect rules for these aliases before publishing their DNS records."
  type        = set(string)
  default     = []
  nullable    = false

  validation {
    condition     = length(setsubtract(var.staged_aliases, local.allowed_aliases)) == 0
    error_message = "Only alternate domains in the site plan can have staged redirects."
  }
}

locals {
  account_id      = "526cd9bd9cf279cbe7e44297327bb2e4"
  primary         = "traviscrist.com"
  allowed_aliases = toset(["tcrist.com", "travisvcrist.com", "traviscrist.me"])
  aliases         = setsubtract(var.site_domains, [local.primary])
  live            = contains(var.site_domains, local.primary)
  zones           = setunion([local.primary], local.aliases, var.staged_aliases)
}

data "cloudflare_zone" "site" {
  for_each = local.zones
  filter = {
    account = { id = local.account_id }
    name    = each.key
    status  = "active"
  }

  lifecycle {
    postcondition {
      condition     = self.account.id == local.account_id && self.name == each.key && self.status == "active" && !self.paused
      error_message = "Confirm that ${each.key} is active and unpaused in the personal Cloudflare account."
    }
  }
}
