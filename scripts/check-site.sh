#!/bin/sh
set -eu

base_url=${1:-https://traviscrist.com/}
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
grep -Fq "rel=\"canonical\" href=\"${base_url}\"" public/index.html
grep -Fq "property=\"og:url\" content=\"${base_url}\"" public/index.html
grep -Eq '<meta name="description" content="[^"]+"' public/index.html
grep -Fq '<meta name="robots" content="noindex">' public/404.html
grep -Fq "<loc>${base_url}</loc>" public/sitemap.xml
grep -Fxq 'User-agent: *' public/robots.txt
grep -Fxq 'Allow: /' public/robots.txt
grep -Fxq "Sitemap: ${base_url}sitemap.xml" public/robots.txt
