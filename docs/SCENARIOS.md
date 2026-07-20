# Deployment scenarios

[简体中文](SCENARIOS.zh-CN.md)

This document shows common split-access patterns. Replace every example address and domain with values provided by your network administrator.

## 1. Existing Internet proxy plus a small set of VPN resources

Goal:

```text
Normal Internet traffic            -> existing Clash Party proxy
vpn.example.com                 -> DIRECT (VPN bootstrap)
internal.example.com            -> EasyConnect-VPN
10.50.10.11 and 10.50.10.12       -> EasyConnect-VPN
Everything else                    -> original Clash profile
```

`routes.conf`:

```text
VPN DOMAIN-SUFFIX internal.example.com
VPN IP 10.50.10.11
VPN IP 10.50.10.12
```

Generate and import:

```bash
easyconnect-mac clash-routes
```

## 2. Preserve local LAN and Sunshine/Moonlight streaming

Assume:

```text
Mac LAN:                    192.168.1.0/24
Sunshine host:              192.168.1.20
Company SSH server:         10.60.20.30
Company web domain:         portal.internal.example.com
```

Use:

```text
VPN DOMAIN portal.internal.example.com
VPN IP 10.60.20.30
DIRECT IP-CIDR 192.168.1.0/24
```

The exact VPN targets appear before the broader local rule. Sunshine, Moonlight, NAS, AirPlay, and other LAN traffic remain local.

## 3. The Mac already reaches another private network

Assume a local office, laboratory, ZeroTier, Tailscale, or another VPN already provides:

```text
192.168.60.0/24
192.168.70.0/24
```

Only three EasyConnect resources are required:

```text
10.50.10.11
10.50.10.12
10.60.20.30
```

Use:

```text
VPN IP 10.50.10.11
VPN IP 10.50.10.12
VPN IP 10.60.20.30
DIRECT IP-CIDR 192.168.60.0/24
DIRECT IP-CIDR 192.168.70.0/24
```

Do not add `VPN IP-CIDR 10.0.0.0/8` merely because the internal servers use `10.x.x.x`. That would also capture the existing local private networks.

## 4. SSH and VS Code only; no browser routing

When only SSH is needed, Clash Party does not need an EasyConnect SOCKS node. Use the direct-only gateway override and OpenSSH `ProxyCommand`:

```bash
easyconnect-mac clash-direct
easyconnect-mac ssh-config vpn-node1 10.50.10.11 <SSH_USER> 22
```

Append the output to `~/.ssh/config`, then test:

```bash
ssh -vvv vpn-node1
```

VS Code Remote-SSH uses the same alias. Other SSH hosts without `ProxyCommand` keep using their original network path.

## 5. Internal website with split DNS

Do not first search for or hard-code the website IP. Prefer:

```text
VPN DOMAIN-SUFFIX internal.example.com
```

The generated Clash node is SOCKS5, allowing the destination hostname to reach the VPN side. This is useful when the public DNS view differs from the internal DNS view.

Test directly through the Docker proxy:

```bash
easyconnect-mac http-test https://portal.internal.example.com/
```

## 6. Overlapping address ranges

Suppose the local LAN is `10.50.0.0/16`, while one authorized VPN server is `10.50.10.11`. Rule order must be:

```text
VPN IP 10.50.10.11
DIRECT IP-CIDR 10.50.0.0/16
```

The generated Mihomo rules are evaluated from top to bottom, so the host `/32` is routed through EasyConnect and the rest of the local `/16` remains direct.

## 7. Termius or a database client

For applications that support per-host SOCKS5 settings, configure only the internal connection:

```text
SOCKS5 address: 127.0.0.1
SOCKS5 port:    easyconnect-mac status
Authentication: none
```

Do not set the EasyConnect proxy as a system-wide proxy inside the application unless every destination should use the organizational VPN.

## 8. Browser-based EasyConnect authentication

The optional callback mapping is off by default. Enable it only when required by the gateway:

```bash
EC_ENABLE_WEB_LOGIN=1 easyconnect-mac recreate
```

The upstream flow uses `https://127.0.0.1:54530` and a self-signed local certificate. If another process owns host port `54530`, the launcher skips this optional mapping rather than breaking VNC/noVNC login.
