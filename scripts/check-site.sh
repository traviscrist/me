#!/bin/sh
set -eu

hugo --panicOnWarning
grep -Fq '<h1>Travis Crist</h1>' public/index.html
grep -Fq 'href="https://github.com/traviscrist"' public/index.html
grep -Fq '<h1>Page not found</h1>' public/404.html
grep -Fq 'href="/"' public/404.html
