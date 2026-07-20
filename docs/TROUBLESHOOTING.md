# Troubleshooting

[简体中文](TROUBLESHOOTING.zh-CN.md)

Work from the bottom of the stack upward: Docker, local port, EasyConnect tunnel, target reachability, application configuration, then Clash routing.

## 1. Collect a safe baseline

```bash
easyconnect-mac show-config
easyconnect-mac status
easyconnect-mac diagnose
```

The diagnostic command does not print a VPN password or SSH private-key content. It can contain internal hostnames and IP addresses; review it before sharing.

## 2. Docker Desktop is not available

Symptoms:

```text
docker: command not found
Cannot connect to the Docker daemon
```

Install and start Docker Desktop. Verify:

```bash
docker info
docker context show
```

The launcher rejects an unexpected remote Docker endpoint by default because otherwise VNC and VPN proxy ports would be created on a remote machine.

## 3. `/dev/net/tun` is unavailable

Test:

```bash
docker run --rm --device /dev/net/tun alpine:3.20 ls -l /dev/net/tun
```

If it fails, restart Docker Desktop and confirm that Linux containers are being used. The upstream EasyConnect image needs the TUN device and `NET_ADMIN` capability.

## 4. A host port is already in use

The launcher normally scans and auto-selects a free high port. To see the owner of a specific port:

```bash
lsof -nP -iTCP:11080 -sTCP:LISTEN
```

If a stopped container has a now-conflicting saved port, `start` attempts to recreate the container while preserving `/root` data. You can do this explicitly:

```bash
easyconnect-mac recreate
```

After recreation, run `status`. Regenerate the Clash override and update SSH configuration if the SOCKS port changed.

## 5. Host port `54530` is occupied

This port is only for an optional EasyConnect browser callback. It is disabled by default. Ordinary VNC/noVNC username-password login does not need it.

Enable it only when required:

```bash
EC_ENABLE_WEB_LOGIN=1 easyconnect-mac recreate
```

If Docker cannot bind it, the launcher continues without that mapping.

## 6. EasyConnect GUI opens but no tunnel appears

Check:

```bash
easyconnect-mac status
```

Look for a `tun` interface inside the container. If none appears:

- complete all authentication steps in the GUI;
- check for a second-factor or web-authentication prompt;
- verify the gateway URL;
- inspect `easyconnect-mac logs` locally;
- try an upstream-compatible image tag such as `7.6.3` when appropriate.

Do not publish full logs without reviewing them for internal details.

## 7. SOCKS listens, but the target is unreachable

First verify the real endpoint instead of a public health-check URL:

```bash
easyconnect-mac test 10.50.10.11 22
easyconnect-mac http-test https://internal.example.com/portal
```

Interpretation:

```text
Connection refused on 127.0.0.1      container/proxy is not listening
SOCKS request rejected               EasyConnect tunnel is not ready or target is denied
SOCKS granted, target timeout        routing, ACL, target address, or firewall issue
SSH banner, authentication failure   network works; SSH user/key is the problem
HTTP 200/30x/401/403                  network works; website auth may still be required
```

## 8. Internal IP works, internal hostname fails

Use SOCKS remote DNS:

```bash
curl --socks5-hostname 127.0.0.1:11080 https://internal.example.com/
```

Do not use `--socks5` when the hostname must be resolved from the VPN side. For Clash Party, route the domain with `DOMAIN` or `DOMAIN-SUFFIX` rather than replacing it with an IP.

To inspect resolution inside the container:

```bash
docker exec easyconnect-vpn sh -lc '
  getent ahostsv4 internal.example.com 2>/dev/null ||
  busybox nslookup internal.example.com 2>/dev/null ||
  nslookup internal.example.com
'
```

Adjust the container name if configured differently.

## 9. SSH works in Terminal but VS Code fails

Confirm that VS Code is reading the same SSH config:

```bash
ssh -G vpn-node1 | grep -Ei 'hostname|user|port|proxycommand'
ssh -vvv vpn-node1
```

Then open **Remote - SSH** output in VS Code. Common causes include:

- VS Code using a different SSH config file;
- a stale hard-coded SOCKS port after `recreate`;
- incorrect remote platform detection;
- remote server prerequisites or disk-space issues;
- SSH key permissions.

## 10. Clash Party SOCKS node shows “timeout”

This may be a false negative. A company/campus VPN may not route public latency-test URLs. Test an authorized intranet target directly.

In Clash Party, confirm:

```text
Mode: Rule
EasyConnect-VPN: EasyConnect-SOCKS
Gateway domain: DIRECT
Internal target: EasyConnect-VPN
Local LAN target: DIRECT
```

Search the Connections view for the internal domain or IP. The actual matched chain is more useful than the node latency badge.

## 11. Browser works through direct curl but not through Clash Party

Regenerate and re-apply the override:

```bash
easyconnect-mac clash-routes
```

Then verify:

- the generated JavaScript is attached to the active profile;
- the profile was re-applied;
- the earlier direct-only override is not attached simultaneously;
- `EasyConnect-VPN` selects `EasyConnect-SOCKS`;
- the target domain/IP appears in `routes.conf`;
- the generated SOCKS port matches `easyconnect-mac status`.

## 12. Local LAN or Sunshine stops working

Add explicit local `DIRECT` rules before any broad catch-all rule:

```text
DIRECT IP-CIDR 192.168.1.0/24
DIRECT IP-CIDR 192.168.60.0/24
```

Remove overly broad VPN rules such as:

```text
VPN IP-CIDR 10.0.0.0/8
```

Use precise `/32` entries for individual VPN servers whenever practical.

## 13. EasyConnect gateway loops through the proxy

Generate and apply:

```bash
easyconnect-mac clash-direct
```

Or use the full selective override:

```bash
easyconnect-mac clash-routes
```

The generated override places the gateway `DIRECT` rule first and adds the gateway hostname to `fake-ip-filter`. The container also receives empty `HTTP_PROXY`, `HTTPS_PROXY`, and `ALL_PROXY` variables.

## 14. Image or server version mismatch

Try only versions documented by the upstream project and compatible with your organization:

```bash
EC_IMAGE_TAG=7.6.3 easyconnect-mac recreate
```

Return to the default:

```bash
EC_IMAGE_TAG=7.6.7 easyconnect-mac recreate
```

Authentication products evolve, and this wrapper cannot guarantee compatibility with every deployment, endpoint-security check, or MFA flow.
