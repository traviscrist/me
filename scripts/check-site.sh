#!/bin/sh
set -eu

base_url=${1:-http://localhost:1313/}
base_url=${base_url%/}/
host_and_path=${base_url#*://}
home_path=/${host_and_path#*/}

hugo --panicOnWarning --baseURL "$base_url"
grep -Fq '<h1>Travis Crist</h1>' public/index.html
grep -Fq 'href="https://github.com/traviscrist"' public/index.html
grep -Fq "rel=\"alternate\" type=\"text/markdown\" href=\"${home_path}index.md\"" public/index.html
grep -Fxq '# Travis Crist' public/index.md
grep -Fxq '[GitHub](https://github.com/traviscrist)' public/index.md
grep -Fq '<h1>Page not found</h1>' public/404.html
grep -Fq "href=\"$home_path\"" public/404.html
