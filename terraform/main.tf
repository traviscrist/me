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
  description = "Domains ready to serve traffic. Start with an empty set for Pages verification."
  type        = set(string)
  nullable    = false

  validation {
    condition = length(var.site_domains) == 0 || (
      contains(var.site_domains, "traviscrist.com") &&
      length(setsubtract(var.site_domains, ["traviscrist.com", "tcrist.com", "travisvcrist.com", "traviscrist.me"])) == 0
    )
    error_message = "Select traviscrist.com before adding aliases and use only domains from the site plan."
  }
}

variable "github_pages_verification" {
  description = "Public DNS challenge value from GitHub account settings. Keep it after verification."
  type        = string
  default     = null

  validation {
    condition     = var.github_pages_verification == null ? true : can(regex("^[a-zA-Z0-9_-]+$", var.github_pages_verification))
    error_message = "Enter just the unquoted verification value from GitHub."
  }
}

locals {
  account_id = "526cd9bd9cf279cbe7e44297327bb2e4"
  primary    = "traviscrist.com"
  aliases    = setsubtract(var.site_domains, [local.primary])
  zones      = var.github_pages_verification == null ? var.site_domains : setunion(var.site_domains, [local.primary])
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
