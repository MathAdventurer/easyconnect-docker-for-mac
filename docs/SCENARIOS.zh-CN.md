# 典型使用场景

[English](SCENARIOS.md)

下列内容展示常见的选择性访问模式。所有示例地址和域名都应替换为网络管理员提供的真实信息。

## 1. 已有互联网代理，只让少量资源进入 VPN

目标：

```text
普通互联网流量                    -> 原 Clash Party 代理
vpn.example.com               -> DIRECT，供 VPN 自身启动
internal.example.com          -> EasyConnect-VPN
10.50.10.11 与 10.50.10.12      -> EasyConnect-VPN
其他流量                          -> 保持原 Clash 配置
```

`routes.conf`：

```text
VPN DOMAIN-SUFFIX internal.example.com
VPN IP 10.50.10.11
VPN IP 10.50.10.12
```

生成并导入：

```bash
easyconnect-mac clash-routes
```

## 2. 保留本地局域网与 Sunshine/Moonlight 串流

假设：

```text
Mac 局域网：                 192.168.1.0/24
Sunshine 主机：              192.168.1.20
公司 SSH 服务器：            10.60.20.30
公司内部网站：               portal.internal.example.com
```

配置：

```text
VPN DOMAIN portal.internal.example.com
VPN IP 10.60.20.30
DIRECT IP-CIDR 192.168.1.0/24
```

精确 VPN 目标写在较宽的本地规则之前。Sunshine、Moonlight、NAS、AirPlay 和其他局域网流量继续走本地。

## 3. Mac 已经能访问另一组私网

假设本地办公室、实验室、ZeroTier、Tailscale 或另一条 VPN 已经提供：

```text
192.168.60.0/24
192.168.70.0/24
```

EasyConnect 只需要访问：

```text
10.50.10.11
10.50.10.12
10.60.20.30
```

配置：

```text
VPN IP 10.50.10.11
VPN IP 10.50.10.12
VPN IP 10.60.20.30
DIRECT IP-CIDR 192.168.60.0/24
DIRECT IP-CIDR 192.168.70.0/24
```

不要因为服务器属于 `10.x.x.x` 就直接配置 `VPN IP-CIDR 10.0.0.0/8`，否则现有本地私网也会被一起捕获。

## 4. 只使用 SSH 和 VS Code，不需要浏览器分流

仅需 SSH 时，不必把 EasyConnect SOCKS 注册为 Clash 节点。使用网关直连覆写与 OpenSSH `ProxyCommand`：

```bash
easyconnect-mac clash-direct
easyconnect-mac ssh-config vpn-node1 10.50.10.11 <SSH_USER> 22
```

把输出追加到 `~/.ssh/config`，然后测试：

```bash
ssh -vvv vpn-node1
```

VS Code Remote-SSH 使用相同别名。没有 `ProxyCommand` 的其他 SSH Host 继续使用原网络路径。

## 5. 使用内外网分离 DNS 的内部网站

不要优先寻找或写死网站 IP，推荐：

```text
VPN DOMAIN-SUFFIX internal.example.com
```

生成的 Clash 节点是 SOCKS5，可把目标域名交给 VPN 一侧处理，适合公网 DNS 与内网 DNS 返回不同结果的情况。

直接测试 Docker 代理：

```bash
easyconnect-mac http-test https://portal.internal.example.com/
```

## 6. 地址段重叠

假设本地 LAN 为 `10.50.0.0/16`，但获授权的 VPN 服务器是 `10.50.10.11`。规则顺序应为：

```text
VPN IP 10.50.10.11
DIRECT IP-CIDR 10.50.0.0/16
```

生成的 Mihomo 规则自上而下匹配，因此该主机 `/32` 走 EasyConnect，其余本地 `/16` 保持直连。

## 7. Termius 或数据库客户端

支持按连接配置 SOCKS5 的应用，只给内部连接设置：

```text
SOCKS5 地址： 127.0.0.1
SOCKS5 端口： easyconnect-mac status 显示的值
认证：        无
```

除非所有目标都应进入组织 VPN，否则不要在应用中把 EasyConnect 设置为全局代理。

## 8. EasyConnect 浏览器认证

可选回调端口默认关闭。只有网关明确要求时才启用：

```bash
EC_ENABLE_WEB_LOGIN=1 easyconnect-mac recreate
```

上游流程使用 `https://127.0.0.1:54530` 与本地自签证书。如果宿主机 `54530` 已被占用，启动器会跳过该可选映射，而不是破坏普通 VNC/noVNC 登录。
