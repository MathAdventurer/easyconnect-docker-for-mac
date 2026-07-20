#!/usr/bin/env bash

set -Eeuo pipefail
IFS=$'\n\t'

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LAUNCHER="$ROOT/bin/easyconnect-mac"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/easyconnect-mac-test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

STATE="$TMP/state"
mkdir -p "$STATE"

printf '[routes] Configure generic gateway\n'
EC_HOME="$STATE" "$LAUNCHER" configure https://vpn.example.com alice >/dev/null
[[ -f "$STATE/config.env" ]] || fail "config.env was not created"
[[ -f "$STATE/routes.conf" ]] || fail "routes.conf was not created"
if grep -Eq '^[A-Za-z_]*PASSWORD=' "$STATE/config.env"; then
  fail "config.env contains a password variable"
fi

cat > "$STATE/ports.env" <<'EOFSTATE'
SOCKS_PORT=19123
HTTP_PORT=19124
VNC_PORT=19125
NOVNC_PORT=19126
WEB_LOGIN_MAPPED=0
IMAGE=hagb/docker-easyconnect:7.6.7
CONTAINER_NAME=easyconnect-vpn
EOFSTATE

cat > "$STATE/routes.conf" <<'EOFROUTES'
VPN DOMAIN-SUFFIX internal.example.com
VPN IP 10.50.10.11
DIRECT IP-CIDR 192.168.60.0/24
DIRECT DOMAIN-SUFFIX home.arpa
EOFROUTES

printf '[routes] Generate Clash Party overrides\n'
EC_HOME="$STATE" "$LAUNCHER" clash-direct "$TMP/direct.js" >/dev/null
EC_HOME="$STATE" "$LAUNCHER" clash-routes "$STATE/routes.conf" "$TMP/routes.js" >/dev/null
[[ -s "$TMP/direct.js" && -s "$TMP/routes.js" ]] || fail "generated override is empty"

if command -v node >/dev/null 2>&1; then
  node --check "$TMP/direct.js" >/dev/null
  node --check "$TMP/routes.js" >/dev/null
  node - "$TMP/routes.js" <<'EOFNODE'
const fs = require('fs');
const vm = require('vm');
const file = process.argv[2];
const context = {};
vm.createContext(context);
vm.runInContext(fs.readFileSync(file, 'utf8'), context, { filename: file });
if (typeof context.main !== 'function') throw new Error('main() is missing');

const input = {
  proxies: [{ name: 'EasyConnect-SOCKS', type: 'direct' }],
  'proxy-groups': [{ name: 'EasyConnect-VPN', type: 'select', proxies: ['DIRECT'] }],
  rules: ['MATCH,Existing-Proxy'],
  dns: { 'fake-ip-filter': [] }
};
const output = context.main(input);
const node = output.proxies.find((item) => item.name === 'EasyConnect-SOCKS');
if (!node || node.type !== 'socks5' || node.server !== '127.0.0.1' || node.port !== 19123) {
  throw new Error('SOCKS node is incorrect');
}
const group = output['proxy-groups'].find((item) => item.name === 'EasyConnect-VPN');
if (!group || group.proxies[0] !== 'EasyConnect-SOCKS') {
  throw new Error('select group is incorrect');
}
const expectedPrefix = [
  'DOMAIN,vpn.example.com,DIRECT',
  'DOMAIN-SUFFIX,internal.example.com,EasyConnect-VPN',
  'IP-CIDR,10.50.10.11/32,EasyConnect-VPN,no-resolve',
  'IP-CIDR,192.168.60.0/24,DIRECT,no-resolve',
  'DOMAIN-SUFFIX,home.arpa,DIRECT'
];
for (let i = 0; i < expectedPrefix.length; i += 1) {
  if (output.rules[i] !== expectedPrefix[i]) {
    throw new Error(`rule ${i} differs: ${output.rules[i]}`);
  }
}
if (!output.dns['fake-ip-filter'].includes('vpn.example.com')) {
  throw new Error('gateway is absent from fake-ip-filter');
}
EOFNODE
else
  printf 'SKIP: node is unavailable.\n'
fi

printf '[routes] Generate SSH configuration\n'
ssh_block="$(EC_HOME="$STATE" "$LAUNCHER" ssh-config vpn-node1 10.50.10.11 alice 22)"
printf '%s\n' "$ssh_block" | grep -q '^Host vpn-node1$' || fail "SSH alias missing"
printf '%s\n' "$ssh_block" | grep -q 'ProxyCommand /usr/bin/nc -X 5 -x 127.0.0.1:19123 %h %p' || \
  fail "SSH ProxyCommand is incorrect"

printf '[routes] Reject invalid route\n'
printf 'VPN IP 999.1.1.1\n' > "$TMP/invalid.conf"
if EC_HOME="$STATE" "$LAUNCHER" clash-routes "$TMP/invalid.conf" "$TMP/invalid.js" >/dev/null 2>&1; then
  fail "invalid IPv4 route was accepted"
fi

printf '[routes] Installer smoke test\n'
INSTALL_DIR="$TMP/bin" "$ROOT/install.sh" >/dev/null
[[ -x "$TMP/bin/easyconnect-mac" ]] || fail "installer did not create executable"
[[ "$("$TMP/bin/easyconnect-mac" version)" == "$(cat "$ROOT/VERSION")" ]] || \
  fail "installed launcher version differs"
INSTALL_DIR="$TMP/bin" EC_HOME="$TMP/no-state" "$ROOT/uninstall.sh" >/dev/null
[[ ! -e "$TMP/bin/easyconnect-mac" ]] || fail "uninstaller did not remove launcher"

printf 'PASS: route and installer checks\n'
