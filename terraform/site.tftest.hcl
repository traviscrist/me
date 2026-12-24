mock_provider "cloudflare" {}

variables {
  account_id                    = "00000000000000000000000000000000"
  cloudflare_personal_api_token = "mock-token"
}

run "reject_empty_personal_token" {
  command = plan

  variables {
    cloudflare_personal_api_token = " "
  }

  expect_failures = [var.cloudflare_personal_api_token]
}

run "publish_hugo_output" {
  command = plan

  assert {
    condition = (
      cloudflare_worker.site.subdomain.enabled &&
      cloudflare_worker_version.site.deploy &&
      cloudflare_worker_version.site.assets.config.not_found_handling == "404-page" &&
      filesha256("${cloudflare_worker_version.site.assets.directory}/index.html") == filesha256("../public/index.html")
    )
    error_message = "The active workers.dev version must serve the Hugo build and its 404 page."
  }
}
