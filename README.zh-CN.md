# easyconnect-docker-for-mac

[English](README.md)

在 macOS 上把EasyConnect 运行于 Docker 容器中，并仅向本机暴露 **SOCKS5 / HTTP 代理端口**。这样可以在访问少量公司或校园内网资源的同时，继续保留现有局域网、Sunshine/Moonlight 串流、NAS，以及 Clash Party/Mihomo 的日常代理线路。

本仓库只包含启动脚本、选择性分流工具、示例和文档，**不包含或再分发 EasyConnect 二进制文件及 Docker 镜像**。

兼容性取决于组织部署的 EasyConnect 服务端版本和认证策略。设备可信检查、终端管控要求，以及部分浏览器/SSO 流程仍可能必须使用官方客户端。

> 仅可访问已获授权的账号和网络资源，并遵守所在学校或公司的信息安全规定。

## 解决什么问题

原生 VPN 客户端可能修改默认路由、DNS 或大范围私网路由。若 Mac 同时需要使用以下网络，就很容易发生冲突：

- 当前本地局域网、实验室网络或家庭网络；
- 本地服务器、NAS、打印机、Sunshine/Moonlight 串流；
- Clash Party/Mihomo 提供的普通互联网代理；
- 只用于访问少数公司或校园网站、SSH 服务器的 EasyConnect VPN。

本项目把 EasyConnect 隔离在 Docker 的网络命名空间中，只向 macOS 提供本地端点：

```text
SOCKS5   127.0.0.1:11080   默认候选端口，会自动避让冲突
HTTP     127.0.0.1:18888   可选
VNC      127.0.0.1:15901   自动选择
noVNC    127.0.0.1:16080   可选，浏览器图形界面
```

脚本不会调用 `route`、`networksetup`，也不会修改 macOS 系统代理。因此 Clash Party 仍然是唯一控制系统代理或 TUN 的应用。

## 架构

```mermaid
flowchart LR
    Apps[macOS 应用] -->|普通互联网流量| Clash[Clash Party / Mihomo]
    Clash --> Internet[原有互联网代理线路]

    Apps -->|SSH ProxyCommand / 应用级 SOCKS| Socks[127.0.0.1:SOCKS]
    Clash -->|仅指定域名和 IP| Socks
    Socks --> Docker[Docker 中的 EasyConnect]
    Docker --> Intranet[公司或校园内网]

    Apps -->|DIRECT| LAN[本地 LAN / NAS / Sunshine]
```

## 主要特性

- **不保存 VPN 密码。** 密码只在 EasyConnect 图形界面中输入。
- **所有端口仅绑定回环地址。** SOCKS5、HTTP、VNC 和 noVNC 均只监听 `127.0.0.1`。
- **不接管宿主机路由。** Docker EasyConnect 不会成为 macOS 默认网关。
- **自动避让端口冲突。** 脚本通过实际绑定测试选择未占用的高位端口。
- **避免代理递归。** EasyConnect 网关强制 `DIRECT`，并加入 Mihomo 的 `fake-ip-filter`。
- **精确分流。** 只有明确列出的域名、IP 或 CIDR 才进入 VPN；本地网段可显式保持 `DIRECT`。
- **支持 SSH 和 VS Code。** 使用 macOS 自带 `nc` 的 SOCKS5 `ProxyCommand`。
- **兼容 Apple Silicon 与 Intel Mac。** 使用上游 GUI 镜像，并自动处理上游要求的 arm64 兼容参数。

## 依赖条件

- macOS；
- [Docker Desktop for Mac](https://docs.docker.com/desktop/setup/install/mac-install/)；
- 已获授权的 EasyConnect 账号与 VPN 网关；
- 可选：[Clash Party](https://github.com/mihomo-party-org/clash-party)，用于浏览器和其他应用的精确分流；
- 可选：VS Code 与 [Remote - SSH 扩展](https://code.visualstudio.com/docs/remote/ssh)。

启动器使用社区项目 [`hagb/docker-easyconnect`](https://github.com/docker-easyconnect/docker-easyconnect) 提供的镜像。根据其上游文档，容器需要 `/dev/net/tun` 和 `NET_ADMIN`，并分别在容器的 `1080`、`8888`、`5901`、`8080` 端口提供 SOCKS5、HTTP、VNC 和可选 noVNC 服务。

## 安装

```bash
git clone git@github.com:MathAdventurer/easyconnect-docker-for-mac.git
cd easyconnect-docker-for-mac
./install.sh
```

安装脚本会把 `easyconnect-mac` 复制到 `~/.local/bin`。确保该目录已加入 `PATH`：

```bash
printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> ~/.zshrc
source ~/.zshrc
```

也可以不安装，直接运行：

```bash
./bin/easyconnect-mac
```

### 仓库结构

```text
bin/easyconnect-mac       启动器与配置生成器
config/                   通用配置示例
examples/                 SSH 与 Mihomo/Clash 示例
docs/                     场景、故障排查和发布教程
tests/                    离线静态测试与路由生成测试
.github/workflows/        GitHub Actions CI
```

运行离线测试：

```bash
make test
```

将源码发布成自己的 GitHub 仓库时，参见 [docs/PUBLISHING.zh-CN.md](docs/PUBLISHING.zh-CN.md)。

## 首次配置

### 1. 配置非敏感的 VPN 网关信息

```bash
easyconnect-mac configure https://vpn.example.com alice
```

会创建：

```text
~/.easyconnect-docker-for-mac/config.env
~/.easyconnect-docker-for-mac/routes.conf
```

配置文件中不会出现密码字段。

### 2. 防止 EasyConnect 网关进入代理递归

先生成仅处理网关的 Clash Party 覆写：

```bash
easyconnect-mac clash-direct
```

然后在 Clash Party 中：

1. 打开「覆写」，导入 `~/.easyconnect-docker-for-mac/clash-party-direct.js`；
2. 打开「订阅管理」，编辑当前订阅，绑定刚导入的覆写并重新应用；
3. 保持「规则 / Rule」模式。系统代理可继续开启，TUN 可开也可关。

导入流程与官方 [Mihomo Party 覆写示例仓库](https://github.com/mihomo-party-org/override-hub)一致。

### 3. 启动 EasyConnect 并登录

推荐顺序：

```text
1. 先启动 Clash Party，并应用网关直连覆写；
2. 启动 Docker Desktop；
3. 启动 Docker EasyConnect；
4. 打开 noVNC，完成 EasyConnect 登录。
```

命令：

```bash
easyconnect-mac start
easyconnect-mac open
```

也可以一条命令完成启动和打开界面：

```bash
easyconnect-mac up
```

脚本会把本地 VNC 密码复制到剪贴板并打开 noVNC。在 EasyConnect 中填写：

```text
网关： https://vpn.example.com
用户： alice
密码：只在 EasyConnect 图形界面中输入
```

### 4. 验证连接

```bash
easyconnect-mac status
easyconnect-mac test 10.50.10.11 22
easyconnect-mac http-test https://internal.example.com/portal
```

访问内部网站时，HTTP `200`、跳转、`401` 或 `403` 都说明 SOCKS 与 VPN 网络链路已经抵达服务；是否有业务权限属于下一层认证问题。

## 使用 Clash Party 做选择性分流

编辑：

```text
~/.easyconnect-docker-for-mac/routes.conf
```

示例：

```text
# 只有这些资源进入 EasyConnect。
VPN DOMAIN-SUFFIX internal.example.com
VPN IP 10.50.10.11
VPN IP 10.50.10.12
VPN IP 10.60.20.30

# 现有局域网继续走本地。
DIRECT IP-CIDR 192.168.50.0/24
DIRECT IP-CIDR 192.168.60.0/24
DIRECT DOMAIN-SUFFIX home.arpa
```

生成 Clash Party JavaScript 覆写：

```bash
easyconnect-mac clash-routes
```

输出文件：

```text
~/.easyconnect-docker-for-mac/clash-party-routes.js
```

在 Clash Party 中导入并绑定该覆写。此时应解除之前的「仅网关直连」覆写，因为选择性分流覆写已经包含相同的网关保护逻辑。

生成的配置会新增：

```text
EasyConnect-SOCKS   本地 SOCKS5 节点
EasyConnect-VPN     选择组：EasyConnect-SOCKS 或 DIRECT
```

确保 `EasyConnect-VPN` 当前选择的是 `EasyConnect-SOCKS`。

### 路由文件语法

```text
POLICY MATCH-TYPE VALUE
```

策略：

```text
VPN
DIRECT
```

支持的匹配类型：

```text
DOMAIN
DOMAIN-SUFFIX
DOMAIN-KEYWORD
IP
IP-CIDR
```

规则按文件中的顺序保留，并插入到原订阅规则之前。如果某一台 VPN 服务器的 `/32` 地址落在更大的本地 `DIRECT` 网段中，应把具体 VPN 目标写在更宽的本地网段之前。

除非组织明确要求，否则不要把整个 `10.0.0.0/8` 送入 EasyConnect。过宽规则可能同时捕获 Docker、虚拟机、局域网、实验室网络和本地串流流量。

### 内部网站优先按域名分流

推荐：

```text
VPN DOMAIN-SUFFIX internal.example.com
```

内部网站可能使用内外网分离 DNS、反向代理、负载均衡或动态地址。直接访问 `https://10.x.x.x/` 还可能破坏 TLS 证书验证和基于 SNI 的虚拟主机路由。

## SSH、终端与 VS Code Remote-SSH

对 SSH 而言，最确定的方式是不依赖 Clash TUN，而是只给需要访问的内网 Host 配置 SOCKS5 `ProxyCommand`。

先查看当前 SOCKS 端口：

```bash
easyconnect-mac status
```

生成单个 Host 配置：

```bash
easyconnect-mac ssh-config vpn-node1 10.50.10.11 <SSH_USER> 22
```

或者在 `~/.ssh/config` 中加入：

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

如果 `easyconnect-mac status` 显示的端口不是 `11080`，应替换为实际端口。macOS 的 `nc` 支持通过 `-X 5 -x proxy:port` 使用 SOCKS5；OpenBSD 手册也明确列出其作为 SSH `ProxyCommand` 的用途。

终端测试：

```bash
ssh -vvv vpn-node1
```

成功后，在 VS Code 中执行：

```text
Remote-SSH: Connect to Host...
→ vpn-node1
```

VS Code 会复用 OpenSSH 配置。三台服务器的完整模板位于 [`examples/ssh_config.example`](examples/ssh_config.example)。

## Termius 与其他应用

对每一台需要走 VPN 的 Termius Host 单独设置：

```text
代理类型： SOCKS5
地址：     127.0.0.1
端口：     easyconnect-mac status 显示的端口
用户名：   留空
密码：     留空
```

其他本地 Host 不要配置代理，它们仍然使用原来的本地网络。

支持 SOCKS5 的应用可直接连接本地端口；不支持单独代理的应用，可以通过生成的 Clash Party 分流规则访问内部服务。

## Sunshine/Moonlight、NAS 与本地服务

Clash Party 开启 TUN 时，应为 Sunshine、Moonlight、NAS、打印机或实验室设备所在网段添加明确的 `DIRECT` 规则：

```text
DIRECT IP-CIDR 192.168.1.0/24
DIRECT IP-CIDR 192.168.60.0/24
```

只有公司或校园目标应写在 `VPN` 规则中。本项目不会默认添加一个全局私网规则，因为某个用户的 VPN 网段可能恰好是另一个用户的本地网段。

更多场景见 [docs/SCENARIOS.zh-CN.md](docs/SCENARIOS.zh-CN.md)。

## 每次使用的最小流程

完成首次配置、覆写、SSH 和成功登录后，日常只需：

```text
1. 启动 Clash Party，保持 Rule 模式；
2. 执行：easyconnect-mac start
3. 需要重新认证时执行：easyconnect-mac open
4. 使用内部网站、SSH、Termius 或 VS Code；
5. 完成后执行：easyconnect-mac stop
```

EasyConnect 停止后，Clash Party 可以继续正常运行。

普通 `stop` / `start` 会保留原端口和分流配置。执行 `recreate` 后应检查 `status`；若 SOCKS 端口发生变化，需要重新生成 `clash-routes`，并更新 SSH 配置中写死的端口。

## 命令汇总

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

## 重要故障说明

### Clash Party 中 EasyConnect SOCKS 节点显示“超时”

这不一定表示 VPN 失败。Clash 的延迟测试通常访问公网测试网址，而组织 VPN 可能只允许内网资源。应直接测试真实目标：

```bash
easyconnect-mac test 10.50.10.11 22
easyconnect-mac http-test https://internal.example.com/portal
```

### `54530` 已被占用

网页回调映射默认关闭。普通 VNC/noVNC 登录并不需要它。只有网关明确要求浏览器认证时才启用：

```bash
EC_ENABLE_WEB_LOGIN=1 easyconnect-mac recreate
```

该上游登录流程可能要求宿主机精确使用 `54530`，因此端口不可用时脚本会安全跳过，不影响普通图形界面登录。

### `/dev/net/tun` 错误

重启 Docker Desktop，然后测试：

```bash
docker run --rm --device /dev/net/tun alpine:3.20 ls -l /dev/net/tun
```

上游镜像需要 `/dev/net/tun` 与 `NET_ADMIN` 创建 VPN 网卡。

### 客户端与服务端版本不匹配

上游项目为不同服务端代际提供了 `7.6.7` 与 `7.6.3` GUI 镜像，可尝试：

```bash
EC_IMAGE_TAG=7.6.3 easyconnect-mac recreate
```

需要固定经过审阅的镜像输入时，可在 `config.env` 中填写完整镜像引用或摘要：

```text
IMAGE_REF=hagb/docker-easyconnect@sha256:<reviewed-digest>
```

`IMAGE_REF` 优先于 `IMAGE_TAG`。不能假设所有 EasyConnect 部署方式和认证流程都兼容社区镜像。

完整排查流程见 [docs/TROUBLESHOOTING.zh-CN.md](docs/TROUBLESHOOTING.zh-CN.md)。

## 安全边界

- 不接受命令行、环境变量或配置文件形式的 VPN 密码；
- 所有映射端口只绑定 `127.0.0.1`；
- 容器获得 `/dev/net/tun` 与 `NET_ADMIN`，但不使用 `--privileged` 或 host network；
- 容器内显式清空宿主机代理环境变量，降低递归代理风险；
- EasyConnect 持久化数据与本地 VNC 密码保存在 `~/.easyconnect-docker-for-mac`，并使用较严格权限；
- VNC 密码是本地界面密码，可能通过 `docker inspect` 被本机用户看到，但它不是 VPN 密码；
- 诊断输出可能包含内部域名和 IP，公开发布前应自行检查；
- 不要提交 `~/.easyconnect-docker-for-mac`、组织内部路由、用户名、日志、凭据、Cookie 或私钥。

安全说明见 [SECURITY.md](SECURITY.md)。

## 上游项目与参考资料

本项目基于或兼容以下项目及文档：

1. [`docker-easyconnect/docker-easyconnect`](https://github.com/docker-easyconnect/docker-easyconnect)：提供社区 Docker 镜像及 EasyConnect 代理/VNC 行为，单独采用 WTFPL；详见其[使用文档](https://github.com/docker-easyconnect/docker-easyconnect/blob/master/doc/usage.md)。
2. [`mihomo-party-org/clash-party`](https://github.com/mihomo-party-org/clash-party)：用于选择性分流的 Mihomo GUI，单独采用 GPL-3.0。
3. [`mihomo-party-org/override-hub`](https://github.com/mihomo-party-org/override-hub)：官方覆写示例与导入流程。
4. [Mihomo 路由规则文档](https://wiki.metacubex.one/en/config/rules/)：规则类型与自上而下匹配语义。
5. [Docker Desktop for Mac 文档](https://docs.docker.com/desktop/setup/install/mac-install/)：Docker 运行环境安装说明。
6. [OpenBSD `nc(1)` 手册](https://man.openbsd.org/nc)：SOCKS5 参数与 SSH `ProxyCommand` 用法。
7. [VS Code Remote Development using SSH](https://code.visualstudio.com/docs/remote/ssh)：Remote-SSH 配置与行为。

EasyConnect 是与深信服相关的专有软件。本仓库是独立项目，不受深信服、Docker、Microsoft 或 Mihomo Party 维护者背书，也不再分发其任何二进制文件。

## 许可证

本仓库原创脚本和文档采用 [MIT License](LICENSE)。上游软件、镜像、商标与依赖继续遵循各自许可证和条款，详见 [NOTICE.md](NOTICE.md)。
