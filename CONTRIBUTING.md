# Contributing

Contributions are welcome when they keep the project small, auditable, and
organization-neutral.

## Ground rules

- Never commit real VPN gateways, usernames, passwords, cookies, private keys,
  internal DNS names, or non-example private IP inventories.
- Use reserved example domains such as `example.com`, `example.net`, and `example.org`, plus
  documentation-only private addresses.
- Do not vendor proprietary EasyConnect binaries or third-party Docker image
  layers.
- Preserve loopback-only port publishing and the no-password design.
- Keep the launcher compatible with the Bash version shipped with supported
  macOS releases; avoid associative arrays and GNU-only command flags.
- Document behavior in both `README.md` and `README.zh-CN.md` when it affects
  users.

## Development

```bash
make test
```

The tests perform Bash syntax checks, JavaScript syntax checks, generic-data
leak checks, route compilation tests, and installer smoke tests without
starting Docker or contacting a VPN.

Optional linting:

```bash
shellcheck bin/easyconnect-mac install.sh uninstall.sh tests/*.sh
```

## Pull requests

A pull request should explain:

1. the user problem;
2. the security and routing implications;
3. how the change was tested on Intel and/or Apple Silicon macOS;
4. whether README and Chinese documentation were updated.

Keep unrelated formatting changes out of functional pull requests.
