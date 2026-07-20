## Summary

Describe the user problem and the change.

## Security and routing impact

- [ ] No real VPN gateway, username, credential, cookie, internal hostname, or private host inventory is included.
- [ ] Published service ports remain bound to `127.0.0.1`.
- [ ] The launcher still does not accept or store a VPN password.
- [ ] The change does not add host networking or `--privileged` mode.
- [ ] Proxy-loop, DNS, route-order, and local-LAN effects were considered.

## Testing

- [ ] `make test`
- [ ] Tested on Apple Silicon macOS
- [ ] Tested on Intel macOS
- [ ] Documentation updated in English
- [ ] Documentation updated in Simplified Chinese

## Notes

Include redacted output only.
