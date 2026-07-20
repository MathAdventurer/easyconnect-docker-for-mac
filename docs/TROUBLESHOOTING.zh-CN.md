# 故障排查

[English](TROUBLESHOOTING.md)

建议从底层向上检查：Docker、本地端口、EasyConnect 隧道、目标可达性、应用配置，最后是 Clash 分流。

## 1. 获取基础状态

```bash
easyconnect-mac show-config
easyconnect-mac status
easyconnect-mac diagnose
```

诊断命令不会输出 VPN 密码或 SSH 私钥内容，但可能包含内部域名和 IP，公开分享前应自行检查。

## 2. Docker Desktop 不可用

常见报错：

```text
docker: command not found
Cannot connect to the Docker daemon
```

安装并启动 Docker Desktop，然后确认：

```bash
docker info
docker context show
```

启动器默认拒绝意外的远程 Docker endpoint，避免把 VPN 与 VNC 端口错误地创建到远程机器上。

## 3. `/dev/net/tun` 不可用

测试：

```bash
docker run --rm --device /dev/net/tun alpine:3.20 ls -l /dev/net/tun
```

失败时先重启 Docker Desktop，并确认使用 Linux containers。上游 EasyConnect 镜像需要 TUN 设备和 `NET_ADMIN` capability。

## 4. 宿主机端口已占用

启动器通常会扫描并自动选择空闲高位端口。查看某个端口的占用者：

```bash
lsof -nP -iTCP:11080 -sTCP:LISTEN
```

若已停止容器保存的旧端口后来被其他程序占用，`start` 会尝试在保留 `/root` 数据的情况下重建容器。也可手动执行：

```bash
easyconnect-mac recreate
```

重建后运行 `status`。如果 SOCKS 端口发生变化，应重新生成 Clash 覆写并更新 SSH 配置。

## 5. `54530` 被占用

该端口只用于可选的 EasyConnect 浏览器回调，默认关闭。普通 VNC/noVNC 用户名密码登录不需要它。

仅在网关要求时启用：

```bash
EC_ENABLE_WEB_LOGIN=1 easyconnect-mac recreate
```

如果 Docker 无法绑定，启动器会跳过此映射继续运行。

## 6. EasyConnect 图形界面打开，但没有 VPN 隧道

运行：

```bash
easyconnect-mac status
```

检查容器中是否出现 `tun` 网卡。如果没有：

- 完成 GUI 中所有认证步骤；
- 检查是否还有二次验证或网页认证提示；
- 核对 VPN 网关地址；
- 在本机查看 `easyconnect-mac logs`；
- 在确有版本差异时尝试上游兼容镜像，例如 `7.6.3`。

完整日志可能包含内部信息，不要未经检查直接公开。

## 7. SOCKS 已监听，但目标不可达

不要先用公网测速地址判断，应测试真实授权目标：

```bash
easyconnect-mac test 10.50.10.11 22
easyconnect-mac http-test https://internal.example.com/portal
```

结果解释：

```text
127.0.0.1 Connection refused       容器或代理没有监听
SOCKS request rejected             VPN 未就绪或目标被策略拒绝
SOCKS granted，但目标超时          路由、ACL、地址或防火墙问题
看到 SSH banner，但认证失败        网络正常，问题在 SSH 用户或密钥
HTTP 200/30x/401/403               网络正常，网站可能仍需业务认证
```

## 8. 内部 IP 可用，但内部域名失败

使用 SOCKS 远程 DNS：

```bash
curl --socks5-hostname 127.0.0.1:11080 https://internal.example.com/
```

内部域名需要由 VPN 一侧解析时，不要使用普通 `--socks5`。Clash Party 中应按 `DOMAIN` 或 `DOMAIN-SUFFIX` 分流，而不是用 IP 替换域名。

查看容器内解析：

```bash
docker exec easyconnect-vpn sh -lc '
  getent ahostsv4 internal.example.com 2>/dev/null ||
  busybox nslookup internal.example.com 2>/dev/null ||
  nslookup internal.example.com
'
```

若修改过容器名，应同步替换。

## 9. 终端 SSH 成功，但 VS Code 失败

确认 VS Code 使用的是同一份 SSH 配置：

```bash
ssh -G vpn-node1 | grep -Ei 'hostname|user|port|proxycommand'
ssh -vvv vpn-node1
```

然后查看 VS Code 的 **Remote - SSH** 输出。常见原因：

- VS Code 指向另一份 SSH config；
- `recreate` 后 SOCKS 端口变化，但 SSH 中仍写着旧端口；
- 远程平台识别错误；
- 远端依赖或磁盘空间问题；
- SSH 私钥权限不正确。

## 10. Clash Party 中 SOCKS 节点显示“超时”

这可能是假阴性。公司或校园 VPN 可能不转发公网延迟测试网址，应直接测试获授权的内网目标。

Clash Party 中确认：

```text
模式：Rule
EasyConnect-VPN：EasyConnect-SOCKS
VPN 网关域名：DIRECT
内部目标：EasyConnect-VPN
本地 LAN 目标：DIRECT
```

在「连接」页面搜索实际内部域名或 IP。真实命中链路比节点延迟标记更有价值。

## 11. 直接 curl 能访问，但浏览器通过 Clash 失败

重新生成并应用覆写：

```bash
easyconnect-mac clash-routes
```

检查：

- 生成的 JavaScript 已绑定到当前订阅；
- 当前订阅已重新应用；
- 没有同时绑定旧的仅网关直连覆写；
- `EasyConnect-VPN` 选择 `EasyConnect-SOCKS`；
- 目标域名/IP 已出现在 `routes.conf`；
- 生成文件中的 SOCKS 端口与 `easyconnect-mac status` 一致。

## 12. 本地 LAN 或 Sunshine 无法使用

加入明确的本地 `DIRECT` 规则：

```text
DIRECT IP-CIDR 192.168.1.0/24
DIRECT IP-CIDR 192.168.60.0/24
```

移除过宽的 VPN 规则，例如：

```text
VPN IP-CIDR 10.0.0.0/8
```

实际可行时，优先为每台 VPN 服务器使用精确 `/32`。

## 13. EasyConnect 网关发生代理循环

生成并应用：

```bash
easyconnect-mac clash-direct
```

或者使用完整选择性覆写：

```bash
easyconnect-mac clash-routes
```

生成的覆写会把网关 `DIRECT` 规则置于最前，并把网关域名加入 `fake-ip-filter`。容器内还会显式清空 `HTTP_PROXY`、`HTTPS_PROXY` 与 `ALL_PROXY`。

## 14. 镜像与服务端版本不匹配

只尝试上游文档列出且适合组织服务端的版本：

```bash
EC_IMAGE_TAG=7.6.3 easyconnect-mac recreate
```

恢复默认：

```bash
EC_IMAGE_TAG=7.6.7 easyconnect-mac recreate
```

认证产品会持续变化，本启动器无法保证兼容所有部署、终端安全检查或 MFA 流程。
