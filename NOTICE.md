# Notices and third-party software

`easyconnect-docker-for-mac` contains original launcher scripts, examples, and
documentation released under the MIT License. It does not redistribute the
EasyConnect client, the `docker-easyconnect` image, Clash Party, Mihomo, Docker
Desktop, VS Code, or OpenBSD `nc`.

## Runtime image

The default runtime image is provided by the independent community project
[`docker-easyconnect/docker-easyconnect`](https://github.com/docker-easyconnect/docker-easyconnect).
That project and its image are licensed and distributed separately. Review its
repository, image contents, license, security notes, and usage documentation
before use.

The image contains or downloads proprietary Sangfor EasyConnect software.
Sangfor EasyConnect and related names and marks belong to their respective
owners. This repository is not affiliated with or endorsed by Sangfor.

## Optional integration

- [`mihomo-party-org/clash-party`](https://github.com/mihomo-party-org/clash-party)
  is an independent project licensed separately under its upstream terms.
- [`mihomo-party-org/override-hub`](https://github.com/mihomo-party-org/override-hub)
  provides examples of the Clash Party override workflow and is licensed
  separately under its upstream terms.
- Docker Desktop, Visual Studio Code, OpenSSH, and OpenBSD `nc` are separate
  products or projects governed by their own licenses and terms.

No third-party source code is vendored in this repository. Generated Clash
Party overrides are configuration produced from the user's local settings.
