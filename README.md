# easyconnect-docker-for-mac

[简体中文](README.zh-CN.md)

Run EasyConnect inside Docker on macOS and expose the VPN as **loopback-only SOCKS5/HTTP proxies**, while leaving your existing LAN routes, Sunshine/Moonlight streaming, NAS access, and Clash Party/Mihomo internet proxy intact.

This repository contains only launcher scripts, selective-routing helpers, examples, and documentation. It does **not** bundle EasyConnect binaries or Docker images.

Compatibility depends on the organization's EasyConnect server version and authentication policy. Device posture checks, endpoint-control requirements, or some browser/SSO flows may still require the official client.

> Use this project only with accounts and network resources you are authorized to access. Follow your university or employer's security policy.

## Problem this project solves

A native VPN client may take over the default route, DNS, or private address ranges. That becomes inconvenient when the Mac already needs to use:

- a local LAN or lab network;
- local servers, NAS devices, printers, or Sunshine/Moonlight streaming;
- Clash Party/Mihomo for normal Internet traffic;
- a company or campus EasyConnect VPN for only a few internal sites and SSH servers.

This project keeps EasyConnect in a Docker network namespace and exposes only local proxy endpoints:

```text
SOCKS5   127.0.0.1:11080   (default candidate; auto-selected)
HTTP     127.0.0.1:18888   (optional)
VNC      127.0.0.1:15901   (auto-selected)
noVNC    127.0.0.1:16080   (optional, browser UI)
```

It does not call `route`, `networksetup`, or modify the macOS system proxy. Clash Party remains the only application controlling the system proxy or TUN mode.

## Architecture

```mermaid
flowchart LR
    Apps[macOS applications] -->|normal Internet traffic| Clash[Clash Party / Mihomo]
    Clash --> Internet[existing Internet proxy]

    Apps -->|SSH ProxyCommand / app-level SOCKS| Socks[127.0.0.1:SOCKS]
    Clash -->|selected domains and IPs only| Socks
    Socks --> Docker[EasyConnect in Docker]
    Docker --> Intranet[company or campus intranet]

    Apps -->|DIRECT| LAN[local LAN / NAS / Sunshine]
```

## Main properties

- **No VPN password in scripts or environment variables.** Enter it only in the EasyConnect GUI.
- **Loopback-only publishing.** SOCKS5, HTTP, VNC, and noVNC bind to `127.0.0.1`, not the LAN.
- **No host route takeover.** Docker EasyConnect does not become the macOS default gateway.
- **Conflict-aware ports.** The launcher tests actual loopback binding and chooses unused high ports.
- **Proxy-loop protection.** The EasyConnect gateway is forced to `DIRECT`, and its hostname is placed in Mihomo's `fake-ip-filter`.
- **Selective routing.** Only explicitly listed domains, IPs, or CIDRs enter EasyConnect; local subnets can remain `DIRECT`.
- **SSH and VS Code support.** OpenSSH uses the macOS `nc` SOCKS5 `ProxyCommand`.
- **Apple Silicon and Intel Mac support.** The launcher uses the upstream GUI image and applies the upstream arm64 compatibility option automatically.

## Requirements

- macOS;
- [Docker Desktop for Mac](https://docs.docker.com/desktop/setup/install/mac-install/);
- an authorized EasyConnect account and gateway;
- optional: [Clash Party](https://github.com/mihomo-party-org/clash-party) for browser/application-level selective routing;
- optional: VS Code plus the [Remote - SSH extension](https://code.visualstudio.com/docs/remote/ssh).

The launcher uses the community [`hagb/docker-easyconnect`](https://github.com/docker-easyconnect/docker-easyconnect) image. Its upstream documentation requires `/dev/net/tun` and `NET_ADMIN`, exposes SOCKS5 on container port `1080`, HTTP on `8888`, VNC on `5901`, and optional noVNC on `8080`.

## Installation

```bash
git clone git@github.com:MathAdventurer/easyconnect-docker-for-mac.git
cd easyconnect-docker-for-mac
./install.sh
```

The installer copies `easyconnect-mac` to `~/.local/bin`. Ensure that directory is in `PATH`:

```bash
printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> ~/.zshrc
source ~/.zshrc
```

You can also skip installation and run `./bin/easyconnect-mac` directly.

### Repository layout

```text
bin/easyconnect-mac       launcher and generators
config/                   generic configuration examples
examples/                 SSH and Mihomo/Clash examples
docs/                     scenarios, troubleshooting, and publishing guides
tests/                    offline static and route-generation tests
.github/workflows/        GitHub Actions CI
```

Run the offline checks with:

```bash
make test
```

To publish a fresh checkout as your own GitHub repository, see [docs/PUBLISHING.md](docs/PUBLISHING.md).

## First-time setup

### 1. Configure the non-secret gateway information

```bash
easyconnect-mac configure https://vpn.example.com alice
```

This creates:

```text
~/.easyconnect-docker-for-mac/config.env
~/.easyconnect-docker-for-mac/routes.conf
```

There is intentionally no password field.

### 2. Protect the EasyConnect gateway from proxy recursion

Generate a direct-only Clash Party override:

```bash
easyconnect-mac clash-direct
```

In Clash Party:

1. Open **Override** and import `~/.easyconnect-docker-for-mac/clash-party-direct.js`.
2. Open **Profiles**, edit the active profile, attach the imported override, save, and re-apply the profile.
3. Keep mode set to **Rule**. System Proxy may remain enabled; TUN is optional.

The import workflow follows the official [Mihomo Party override examples](https://github.com/mihomo-party-org/override-hub).

### 3. Start EasyConnect and log in

Recommended order:

```text
1. Start Clash Party and apply the direct override.
2. Start Docker Desktop.
3. Start Docker EasyConnect.
4. Open noVNC and complete EasyConnect authentication.
```

Commands:

```bash
easyconnect-mac start
easyconnect-mac open
```

Or use one command:

```bash
easyconnect-mac up
```

The launcher copies the local VNC password to the clipboard and opens noVNC. Inside EasyConnect, enter:

```text
Gateway:  https://vpn.example.com
Username: alice
Password: enter only in the EasyConnect GUI
```

### 4. Verify the tunnel

```bash
easyconnect-mac status
easyconnect-mac test 10.50.10.11 22
easyconnect-mac http-test https://internal.example.com/portal
```

For an internal website, an HTTP `200`, redirect, `401`, or `403` proves that SOCKS and VPN routing reached the service; authentication is a separate layer.

## Selective routing with Clash Party

Edit:

```text
~/.easyconnect-docker-for-mac/routes.conf
```

Example:

```text
# Only these resources use EasyConnect.
VPN DOMAIN-SUFFIX internal.example.com
VPN IP 10.50.10.11
VPN IP 10.50.10.12
VPN IP 10.60.20.30

# Existing local networks remain local.
DIRECT IP-CIDR 192.168.50.0/24
DIRECT IP-CIDR 192.168.60.0/24
DIRECT DOMAIN-SUFFIX home.arpa
```

Compile it into a Clash Party JavaScript override:

```bash
easyconnect-mac clash-routes
```

This creates:

```text
~/.easyconnect-docker-for-mac/clash-party-routes.js
```

Import it in Clash Party and attach it to the active profile. Detach the earlier direct-only override; the selective override already contains the gateway protection.

The generated profile adds:

```text
EasyConnect-SOCKS   local SOCKS5 node
EasyConnect-VPN     select group: EasyConnect-SOCKS or DIRECT
```

Keep `EasyConnect-VPN` set to `EasyConnect-SOCKS`.

### Route file syntax

```text
POLICY MATCH-TYPE VALUE
```

Policies:

```text
VPN
DIRECT
```

Supported match types:

```text
DOMAIN
DOMAIN-SUFFIX
DOMAIN-KEYWORD
IP
IP-CIDR
```

Rules are preserved in file order and then inserted before the original profile rules. Put a specific VPN host `/32` before a broader local `DIRECT` subnet when they overlap.

Avoid routing all of `10.0.0.0/8` through EasyConnect unless the organization explicitly requires it. Such a rule can capture unrelated Docker, VM, LAN, lab, and streaming traffic.

### Internal websites: use the domain, not a guessed IP

Prefer:

```text
VPN DOMAIN-SUFFIX internal.example.com
```

An internal website may use split DNS, a reverse proxy, a load balancer, or changing addresses. Directly opening `https://10.x.x.x/` can also break TLS certificate validation and SNI-based virtual hosting.

## SSH, Terminal, and VS Code Remote-SSH

For SSH, the most deterministic method is to bypass Clash entirely and give only the internal hosts a SOCKS5 `ProxyCommand`.

Check the selected port:

```bash
easyconnect-mac status
```

Generate one host block:

```bash
easyconnect-mac ssh-config vpn-node1 10.50.10.11 <SSH_USER> 22
```

Or add the following to `~/.ssh/config`:

```sshconfig
Host vpn-node1
    HostName 10.50.10.11
    User <SSH_USER>
    Port 22
    ProxyCommand /usr/bin/nc -X 5 -x 127.0.0.1:11080 %h %p
    ServerAliveInterval 30
    ServerAliveCountMax 3

Host vpn-node2
    HostName 10.50.10.12
    User <SSH_USER>
    Port 22
    ProxyCommand /usr/bin/nc -X 5 -x 127.0.0.1:11080 %h %p
    ServerAliveInterval 30
    ServerAliveCountMax 3

Host vpn-node3
    HostName 10.60.20.30
    User <SSH_USER>
    Port 22
    ProxyCommand /usr/bin/nc -X 5 -x 127.0.0.1:11080 %h %p
    ServerAliveInterval 30
    ServerAliveCountMax 3
```

Replace `11080` if `easyconnect-mac status` reports another port. macOS `nc` supports SOCKS5 through `-X 5 -x proxy:port`; the OpenBSD manual explicitly documents `nc` as an SSH `ProxyCommand` transport.

Test in Terminal:

```bash
ssh -vvv vpn-node1
```

Then choose `vpn-node1` from **Remote-SSH: Connect to Host...** in VS Code. VS Code reuses the OpenSSH configuration.

A complete three-host template is available at [`examples/ssh_config.example`](examples/ssh_config.example).

## Termius and other applications

For each internal Termius host, configure:

```text
Proxy type: SOCKS5
Address:    127.0.0.1
Port:       the value from easyconnect-mac status
Username:   blank
Password:   blank
```

Do not set a proxy on unrelated LAN hosts. They will continue to use the normal local route.

Applications that support SOCKS5 can connect directly to the loopback proxy. Applications that do not support a per-app proxy can use the generated Clash Party rules.

## Sunshine/Moonlight, NAS, and local services

When Clash Party TUN is enabled, add explicit `DIRECT` rules for the local networks that host Sunshine, Moonlight, NAS, printers, or lab machines:

```text
DIRECT IP-CIDR 192.168.1.0/24
DIRECT IP-CIDR 192.168.60.0/24
```

Only list the company/campus destinations under `VPN`. The project deliberately does not add a global private-address rule because one user's VPN subnet may be another user's local subnet.

More examples are in [docs/SCENARIOS.md](docs/SCENARIOS.md).

## Daily minimal workflow

After first-time configuration, route generation, SSH setup, and successful login:

```text
1. Start Clash Party in Rule mode.
2. Run: easyconnect-mac start
3. Run: easyconnect-mac open   # only when login/re-authentication is needed
4. Use the internal website, SSH, Termius, or VS Code.
5. Run: easyconnect-mac stop
```

Clash Party can remain running after EasyConnect stops.

Normal `stop`/`start` preserves the same ports and generated routing configuration. After `recreate`, check `status`; if the SOCKS port changed, regenerate `clash-routes` and update any hard-coded SSH `ProxyCommand` port.

## Commands

```bash
easyconnect-mac configure [VPN_URL] [VPN_USER]
easyconnect-mac show-config
easyconnect-mac routes-init [FILE]

easyconnect-mac start
easyconnect-mac up
easyconnect-mac stop
easyconnect-mac restart
easyconnect-mac recreate
easyconnect-mac status
easyconnect-mac open
easyconnect-mac logs

easyconnect-mac test HOST [PORT]
easyconnect-mac http-test URL
easyconnect-mac ssh-config ALIAS HOST USER [PORT]

easyconnect-mac clash-direct [OUTPUT]
easyconnect-mac clash-routes [ROUTES_FILE] [OUTPUT]
easyconnect-mac clash-info

easyconnect-mac diagnose
easyconnect-mac remove
easyconnect-mac purge
```

## Important troubleshooting notes

### Clash Party shows the EasyConnect SOCKS node as “timeout”

That does not necessarily mean the VPN is broken. Clash health checks commonly use a public URL, while an organization VPN may allow only intranet resources. Test the real destination instead:

```bash
easyconnect-mac test 10.50.10.11 22
easyconnect-mac http-test https://internal.example.com/portal
```

### `54530` is already in use

Web callback mapping is disabled by default. Normal VNC/noVNC login does not require it. Enable it only when the gateway specifically requires browser-based authentication:

```bash
EC_ENABLE_WEB_LOGIN=1 easyconnect-mac recreate
```

The exact host port `54530` may be required by that upstream flow, so the launcher skips it safely when unavailable.

### `/dev/net/tun` error

Restart Docker Desktop, then test:

```bash
docker run --rm --device /dev/net/tun alpine:3.20 ls -l /dev/net/tun
```

The upstream image requires `/dev/net/tun` and `NET_ADMIN` to create the VPN interface.

### Version mismatch

The upstream project documents GUI image tags `7.6.7` and `7.6.3` for different server generations. Try:

```bash
EC_IMAGE_TAG=7.6.3 easyconnect-mac recreate
```

For a reviewed, reproducible image input, set a full reference or digest in `config.env`:

```text
IMAGE_REF=hagb/docker-easyconnect@sha256:<reviewed-digest>
```

`IMAGE_REF` overrides `IMAGE_TAG`. Do not assume that every EasyConnect deployment or authentication method is compatible with the community image.

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for a diagnostic decision tree.

## Security model

- VPN passwords are never accepted as CLI arguments, environment variables, or config entries.
- Published ports bind to `127.0.0.1` only.
- The container receives `/dev/net/tun` and `NET_ADMIN`, but not `--privileged` or host networking.
- Host proxy variables are cleared inside the container to reduce recursive proxying.
- Persistent EasyConnect data and the local VNC password are stored under `~/.easyconnect-docker-for-mac` with restrictive permissions.
- The VNC password is a local UI password and may be visible in `docker inspect`; it is not the VPN credential.
- Diagnostic output can contain internal hostnames and IP addresses. Review it before posting publicly.
- Do not commit `~/.easyconnect-docker-for-mac`, organization routes, usernames, logs, credentials, cookies, or private keys.

Security policy: [SECURITY.md](SECURITY.md).

## Upstream projects and references

This wrapper builds on or interoperates with the following projects and documentation:

1. [`docker-easyconnect/docker-easyconnect`](https://github.com/docker-easyconnect/docker-easyconnect) — community Docker images and EasyConnect proxy/VNC behavior; licensed separately under WTFPL. See its [usage documentation](https://github.com/docker-easyconnect/docker-easyconnect/blob/master/doc/usage.md).
2. [`mihomo-party-org/clash-party`](https://github.com/mihomo-party-org/clash-party) — Mihomo GUI used for selective routing; licensed separately under GPL-3.0.
3. [`mihomo-party-org/override-hub`](https://github.com/mihomo-party-org/override-hub) — official override examples and import workflow.
4. [Mihomo route-rule documentation](https://wiki.metacubex.one/en/config/rules/) — rule types and top-to-bottom matching semantics.
5. [Docker Desktop for Mac documentation](https://docs.docker.com/desktop/setup/install/mac-install/) — Docker runtime installation.
6. [OpenBSD `nc(1)` manual](https://man.openbsd.org/nc) — SOCKS5 options and SSH `ProxyCommand` usage.
7. [VS Code Remote Development using SSH](https://code.visualstudio.com/docs/remote/ssh) — Remote-SSH setup and behavior.

EasyConnect is proprietary software associated with Sangfor. This repository is independent, is not endorsed by Sangfor, Docker, Microsoft, or the Mihomo Party maintainers, and redistributes none of their binaries.

## License

The original scripts and documentation in this repository are released under the [MIT License](LICENSE). Upstream software, images, trademarks, and dependencies retain their own licenses and terms. See [NOTICE.md](NOTICE.md).
