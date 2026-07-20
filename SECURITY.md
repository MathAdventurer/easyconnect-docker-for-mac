# Security policy

## Scope

This project is a local launcher and configuration generator. It starts a
third-party Docker image, publishes selected container ports to loopback, and
generates optional Clash Party routing overrides. It is not a VPN
implementation and does not control the security of the proprietary
EasyConnect client or the upstream image.

## Reporting a vulnerability

Do not post credentials, cookies, internal hostnames, private IP inventories,
VPN logs, SSH keys, or organization-specific configuration in a public issue.
Use GitHub's private vulnerability reporting feature when it is enabled for the
repository. Otherwise, contact the maintainer privately using the contact
method listed on the maintainer's GitHub profile.

Please include:

- project version and macOS architecture;
- Docker Desktop and image tag;
- a minimal reproduction with all organization-specific values redacted;
- expected and actual behavior;
- an assessment of whether credentials or internal network access are exposed.

## Security design

- The launcher has no VPN password option and does not read a VPN password.
- Host endpoints are published on `127.0.0.1` only.
- The container receives `/dev/net/tun` and `NET_ADMIN`; it does not receive
  host networking or `--privileged` access.
- Proxy environment variables are cleared inside the container to reduce
  accidental recursive proxying.
- State files are created under `~/.easyconnect-docker-for-mac` with restrictive
  permissions.
- The generated VNC password protects only the local EasyConnect GUI. Because
  it is passed to the container as an environment variable, a user with access
  to the local Docker daemon can inspect it. It must not be reused elsewhere.

## User responsibilities

- Use only accounts and resources you are authorized to access.
- Review the upstream image before running it and pin an image digest when your
  threat model requires reproducible supply-chain inputs.
- Keep Docker Desktop, macOS, the upstream image, and related clients updated.
- Do not expose SOCKS5, HTTP, VNC, or noVNC ports on `0.0.0.0` or a LAN address.
- Review diagnostic output before sharing it.
- Follow your employer's or university's VPN, endpoint, data, and remote-access
  policies. Some organizations prohibit unofficial clients or containers.
