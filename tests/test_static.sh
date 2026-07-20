#!/usr/bin/env bash

set -Eeuo pipefail
IFS=$'\n\t'

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

printf '[static] Bash syntax\n'
for file in bin/easyconnect-mac install.sh uninstall.sh tests/*.sh; do
  bash -n "$file" || fail "bash -n failed for $file"
done

printf '[static] JavaScript syntax\n'
if command -v node >/dev/null 2>&1; then
  while IFS= read -r file; do
    node --check "$file" >/dev/null || fail "node --check failed for $file"
  done < <(find examples -type f -name '*.js' -print | sort)
else
  printf 'SKIP: node is unavailable; generated-JavaScript tests will be skipped.\n'
fi

printf '[static] Required files and modes\n'
for file in \
  README.md README.zh-CN.md LICENSE NOTICE.md SECURITY.md CONTRIBUTING.md \
  CHANGELOG.md VERSION config/config.example.env config/routes.example.conf; do
  [[ -f "$file" ]] || fail "missing $file"
done
for file in bin/easyconnect-mac install.sh uninstall.sh tests/test_static.sh tests/test_routes.sh; do
  [[ -x "$file" ]] || fail "$file is not executable"
done

version="$(tr -d '\r\n' < VERSION)"
script_version="$(sed -n 's/^VERSION="\([^"]*\)"/\1/p' bin/easyconnect-mac | head -n 1)"
[[ -n "$version" && "$version" == "$script_version" ]] || \
  fail "VERSION ($version) and launcher version ($script_version) differ"

printf '[static] Organization-neutral examples
'
scan_targets=(
  README.md README.zh-CN.md bin config docs examples install.sh uninstall.sh
  LICENSE NOTICE.md SECURITY.md CONTRIBUTING.md CHANGELOG.md
)
if grep -RniIE --   '/Users/[^<[:space:]]+|/home/[A-Za-z0-9._-]+|https?://[^[:space:])]+\.edu\.cn|BEGIN (RSA |OPENSSH |EC )?PRIVATE KEY'   "${scan_targets[@]}" >/dev/null 2>&1; then
  grep -RniIE --     '/Users/[^<[:space:]]+|/home/[A-Za-z0-9._-]+|https?://[^[:space:])]+\.edu\.cn|BEGIN (RSA |OPENSSH |EC )?PRIVATE KEY'     "${scan_targets[@]}" >&2 || true
  fail "found a non-generic path, institutional URL, or private-key block"
fi
grep -Rqi -- 'vpn.example.com' README.md README.zh-CN.md config docs examples bin ||   fail "generic VPN example domain is missing"

printf '[static] Security invariants\n'
if grep -nE -- '--privileged|--network[= ]host|-p[[:space:]]+"?0\.0\.0\.0:' bin/easyconnect-mac >/dev/null; then
  fail "launcher contains privileged, host-network, or non-loopback publishing"
fi
loopback_publish="127.0.0.1:\${socks_port}:1080"
grep -Fq "$loopback_publish" bin/easyconnect-mac || \
  fail "SOCKS5 is not explicitly loopback-published"
grep -q 'No VPN password variable is supported by design' bin/easyconnect-mac || \
  fail "no-password invariant is missing"

printf '[static] Line endings\n'
while IFS= read -r file; do
  if LC_ALL=C grep -q $'\r' "$file"; then
    fail "CRLF line ending found in $file"
  fi
done < <(find . -type f \
  ! -path './.git/*' ! -path './dist/*' \
  \( -name '*.sh' -o -name '*.md' -o -name '*.js' -o -name '*.yml' \
     -o -name '*.yaml' -o -name '*.conf' -o -name '*.env' -o -name 'Makefile' \
     -o -name 'VERSION' -o -name 'LICENSE' -o -name '.gitignore' \
     -o -name '.editorconfig' \) -print)

if command -v shellcheck >/dev/null 2>&1; then
  printf '[static] ShellCheck\n'
  shellcheck -x bin/easyconnect-mac install.sh uninstall.sh tests/*.sh
else
  printf 'SKIP: shellcheck is unavailable.\n'
fi

printf 'PASS: static checks\n'
