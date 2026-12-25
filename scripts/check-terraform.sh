#!/bin/sh
set -eu
cd "$(dirname "$0")/../terraform"

terraform fmt -check -recursive
terraform init -backend=false -input=false -lockfile=readonly
terraform validate
terraform test
