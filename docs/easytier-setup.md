# EasyTier 安装与组网配置指南

这份文档从“完全没用过 VPN”的角度解释 EasyTier，并给出一条可以照着复现的安装路线。读完你应当知道：EasyTier 是什么、每个配置项在做什么、如何在一台新机器上装好、如何把第二台设备加入同一个虚拟网络，以及出问题时先看哪里。

本文以本仓库当前的 `easytier` Stow 包和 EasyTier `v2.6.4` 为基准。实际安装包和 SHA256 都写在下文，版本变化时请同步更新。

## 1. EasyTier 是什么

EasyTier 是一个去中心化的异地组网工具。你可以把它理解成“不依赖中心服务器的虚拟局域网”：

- 每台设备运行一个 `easytier-core` 进程，加入同一个虚拟网络。
- 每台设备获得一个虚拟 IP，例如 `10.144.144.1`。
- 设备之间优先尝试 P2P 直连；直连失败时，通过公共共享节点或自己搭建的共享节点中转。
- 数据默认加密，网络名称和网络密码共同决定“谁可以加入这个网络”。

它和传统 VPN 的区别是：没有一个必须始终在线的中心网关。公共共享节点只负责发现、牵线或中转，不决定你的虚拟 IP，也不保存你的业务数据。

### 1.1 先认识几个词

| 词 | 通俗解释 |
| --- | --- |
| 节点 / peer | 一台运行 EasyTier 的设备 |
| `network_name` | 虚拟网络的名字，类似 Wi-Fi 名称 |
| `network_secret` | 虚拟网络的密码，只有名称和密码都相同才能加入 |
| 虚拟 IP | EasyTier 自己分配的地址，和家里路由器的 `192.168.x.x` 互不干扰 |
| 共享节点 | 帮助两个 NAT 后的节点互相发现或转发流量的公网节点 |
| P2P | 两台设备直接传输，不经过共享节点中转 |
| TUN | 系统里的虚拟网卡，有了它才能像访问局域网一样访问虚拟 IP |
| 无 TUN 模式 | 不创建虚拟网卡，免 root，但不能主动访问其他节点的虚拟 IP |

### 1.2 当前这台机器采用的方案

当前环境是 Debian 13 / aarch64，并且普通用户无法通过 `sudo` 获得 root。因此本次安装采用“用户级二进制 + 用户级 systemd 服务 + 无 TUN 模式”：

- 二进制：`~/.local/bin/easytier-core`、`~/.local/bin/easytier-cli`
- 配置：`~/.config/easytier/config.toml`
- 用户服务：`~/.config/systemd/user/easytier.service`
- 虚拟地址：`10.144.144.1`
- 传输加密：开启
- RPC 管理接口：只监听 `127.0.0.1:15888`

无 TUN 模式不需要 root，适合“先加入网络、让其他节点访问本机服务、用 SOCKS5/端口转发访问远端”的场景。如果你有 root，建议按第 8 节改成系统级 TUN 服务。

## 2. 安装前检查

先确认系统架构和基础工具：

```bash
uname -m
command -v curl unzip sha256sum
```

本机是 `aarch64`，对应发布包 `easytier-linux-aarch64-v2.6.4.zip`。常见对应关系：

| `uname -m` | Release 包中的架构 |
| --- | --- |
| `x86_64` | `x86_64` |
| `aarch64` / `arm64` | `aarch64` |
| `armv7l` | `armv7` 或 `armv7hf`（看 CPU 是否支持硬浮点） |

安装 `curl` 和 `unzip`：

```bash
# Debian / Ubuntu
sudo apt update
sudo apt install curl unzip

# Arch Linux
sudo pacman -S --needed curl unzip
```

后面的安装命令不依赖发行版包管理器，直接把官方静态二进制放进用户目录，因此在 Debian、Arch 和大多数 glibc Linux 上都能复现。

## 3. 安装二进制

以下命令固定版本、固定 URL 并校验 SHA256。不要跳过校验：网络下载内容一旦被替换，执行二进制就等于把机器交给别人。

```bash
set -euo pipefail

VERSION="v2.6.4"
ARCH="aarch64"
ZIP="easytier-linux-${ARCH}-${VERSION}.zip"
URL="https://github.com/EasyTier/EasyTier/releases/download/${VERSION}/${ZIP}"
EXPECTED_SHA256="f533ec25a7ea714e09f645615012200278058525795cc3bb690ff011aec1a70f"

curl -fL --retry 3 "$URL" -o "/tmp/${ZIP}"
echo "${EXPECTED_SHA256}  /tmp/${ZIP}" | sha256sum -c -

rm -rf /tmp/easytier-release
mkdir -p /tmp/easytier-release
unzip -q "/tmp/${ZIP}" -d /tmp/easytier-release

install -d -m 0755 "$HOME/.local/bin" "$HOME/.local/share/easytier"
install -m 0755 "/tmp/easytier-release/easytier-linux-${ARCH}/easytier-core" "$HOME/.local/bin/easytier-core"
install -m 0755 "/tmp/easytier-release/easytier-linux-${ARCH}/easytier-cli" "$HOME/.local/bin/easytier-cli"

"$HOME/.local/bin/easytier-core" --version
"$HOME/.local/bin/easytier-cli" --version
```

正常输出类似：

```text
easytier-core 2.6.4-8428a89d
easytier-cli 2.6.4-8428a89d
```

`~/.local/bin` 通常已经在 PATH 中。若提示 `command not found`，先执行：

```bash
export PATH="$HOME/.local/bin:$PATH"
```

并把这一行放进 shell 的启动文件。安装记录写在 `~/.local/share/easytier/INSTALL.txt`，便于以后核对来源和版本。

## 4. 配置目录与 Stow 部署

本仓库新增了顶层 `easytier` 包，包含：

```text
easytier/
└── .config/
    ├── easytier/
    │   └── config.example.toml
    └── systemd/
        └── user/
            └── easytier.service
```

先预览再部署：

```bash
cd ~/Projects/dotfiles

stow -d . -t ~ -n -v --no-folding easytier
stow -d . -t ~ --no-folding easytier
```

部署结果是：

- `~/.config/easytier/config.example.toml` 指向仓库中的示例。
- `~/.config/systemd/user/easytier.service` 指向仓库中的 unit。
- 真正的 `~/.config/easytier/config.toml` 不由 Stow 管理，也不会进入 Git。

## 5. 生成真实配置

示例里的 `CHANGE_ME_*` 不能直接使用。先生成一个只有自己能读的配置：

```bash
set -euo pipefail

install -d -m 0700 "$HOME/.config/easytier"
umask 077

NETWORK_NAME="easytier-$(openssl rand -hex 4)"
NETWORK_SECRET="$(openssl rand -hex 24)"

cat > "$HOME/.config/easytier/config.toml" <<EOF
instance_name = "easytier-node"
hostname = "$(hostname)"

dhcp = false
ipv4 = "10.144.144.1"

listeners = [
    "tcp://0.0.0.0:11010",
    "udp://0.0.0.0:11010",
]

exit_nodes = []

[[peer]]
uri = "tcp://225284.xyz:11010"

[[peer]]
uri = "tcp://183.230.36.171:11010"

[network_identity]
network_name = "${NETWORK_NAME}"
network_secret = "${NETWORK_SECRET}"

[flags]
default_protocol = "tcp"
enable_encryption = true
enable_ipv6 = true
mtu = 1380
latency_first = false
enable_exit_node = false
no_tun = true
EOF

chmod 600 "$HOME/.config/easytier/config.toml"
```

查看网络名（可以分享）：

```bash
sed -n 's/^network_name = "\(.*\)"/\1/p' ~/.config/easytier/config.toml
```

查看网络密码（只用于把设备加入同一网络，不要发到群聊或提交到 Git）：

```bash
sed -n 's/^network_secret = "\(.*\)"/\1/p' ~/.config/easytier/config.toml
```

如果 `openssl` 不存在，先安装 `openssl`；也可以用密码管理器生成 32 字节以上的随机字符串。**不要使用 `123456`、`password` 或网络名称本身当密码。**

## 6. 配置逐项解释

### 6.1 顶层字段

| 字段 | 当前值 | 作用与建议 |
| --- | --- | --- |
| `instance_name` | `easytier-node` | 同一台机器运行多个 EasyTier 实例时用于区分；单实例随便起 |
| `hostname` | 本机主机名 | 在 `easytier-cli peer` 中显示，方便认设备 |
| `dhcp` | `false` | 关闭自动地址，避免节点多了以后地址漂移 |
| `ipv4` | `10.144.144.1` | 本节点虚拟 IP；同网段其他节点用 `.2`、`.3`，不能重复 |
| `listeners` | TCP/UDP `11010` | 接受其他节点连接；被防火墙挡住时仍可能通过共享节点连接 |
| `exit_nodes` | `[]` | 不把全部流量交给出口节点；需要全局代理时才填写 |

`rpc_portal` 是进程级参数，不属于单个网络实例。EasyTier v2.6.4 即使读到 TOML 中的
`rpc_portal` 也不会采用，必须写在命令行里。因此本包的 `easytier.service` 使用：

```ini
ExecStart=%h/.local/bin/easytier-core -c %h/.config/easytier/config.toml --rpc-portal 127.0.0.1:15888
```

这样 `easytier-cli` 只能从本机管理 EasyTier，管理端口不会暴露到局域网。

### 6.2 共享节点

`[[peer]]` 可以写多个。EasyTier 会尝试所有地址，任意一个可用就能继续组网：

```toml
[[peer]]
uri = "tcp://225284.xyz:11010"

[[peer]]
uri = "tcp://183.230.36.171:11010"
```

这两个是本文生成配置时实测 TCP 可连的公共共享节点。它们不是本仓库维护的服务，可用性和隐私策略可能变化，生产环境应换成自己控制的共享节点或固定公网节点。

> 官方安装脚本中的 `public.easytier.top` 在本次安装网络中无法解析，所以没有采用。遇到“连不上共享节点”时，先用 `getent hosts 域名` 和 TCP 连通性测试确认节点本身是否在线。

### 6.3 网络身份

```toml
[network_identity]
network_name = "你的网络名"
network_secret = "你的随机密码"
```

这两个值必须让所有节点完全一致。网络名用于区分不同虚拟网络，密码用于认证和派生加密材料。只改 `ipv4` 不改这两个值，节点仍然进不了同一个网络。

### 6.4 行为开关

| 字段 | 当前值 | 作用 |
| --- | --- | --- |
| `default_protocol` | `tcp` | 连共享节点时优先使用 TCP，适合 UDP 被限制的网络 |
| `enable_encryption` | `true` | 节点间通信加密，必须与对端一致 |
| `enable_ipv6` | `true` | 有 IPv6 时同时尝试 IPv6 路径 |
| `mtu` | `1380` | 防止叠加隧道后分片；网络异常时可尝试 `1360` |
| `latency_first` | `false` | 默认走最短路径；要低延迟可改 `true` |
| `enable_exit_node` | `false` | 不允许别人把本机当全局出口 |
| `no_tun` | `true` | 不创建虚拟网卡，免 root，但有功能限制 |

无 TUN 模式的具体限制：

- 可以加入网络，其他节点可以访问本机的虚拟 IP 和服务。
- 本机不能像访问局域网一样主动 `ping` 或 `ssh` 其他节点的虚拟 IP。
- 需要主动访问远端时，使用 EasyTier 的 SOCKS5 或端口转发功能，或者改用有 root 的 TUN 模式。

## 7. 启动与验证

### 7.1 启用用户服务

```bash
systemctl --user daemon-reload
systemctl --user enable --now easytier.service
systemctl --user status --no-pager easytier.service
```

看实时日志：

```bash
journalctl --user -u easytier.service -f
```

如果 `journalctl` 提示没有日志文件，这是当前系统未启用持久化 journal，不代表服务失败；直接看 `systemctl --user status --no-pager easytier.service` 末尾的最近日志即可。

关键成功标志：

- `new listener added listener=tcp://0.0.0.0:11010`
- `new listener added listener=udp://0.0.0.0:11010`
- 出现 `reconnect succ` 或持续有共享节点连接

### 7.2 用 CLI 查看状态

```bash
easytier-cli node
easytier-cli peer
easytier-cli route
```

`easytier-cli node` 看本机虚拟 IP、监听端口和 NAT 类型；`peer` 看当前能看到的节点；`route` 看去各个虚拟 IP 的下一跳。刚启动时 peer 列表可能为空，等几秒再刷新。

### 7.3 加入第二台设备

在新设备上安装 EasyTier，然后使用同一个 `network_name` 和 `network_secret`，只改三处：

```toml
hostname = "phone-or-laptop"
ipv4 = "10.144.144.2"
```

其余字段保持不变。启动后两台设备应该能在 `easytier-cli peer` 中看到对方。如果你在新设备上使用 TUN 模式，把 `no_tun` 改为 `false` 并以 root 启动。

两台设备都在 NAT 后面时，先尝试 P2P；P2P 失败会自动走共享节点中转，速度可能下降，但仍能连通。

## 8. 有 root 时改成完整 TUN 模式

用户级服务的最大限制是 `no_tun = true`。如果这台机器以后能使用 root，可以做系统级部署：

1. 把二进制安装到 `/opt/easytier` 或 `/usr/local/bin`。
2. 把配置放到 `/etc/easytier/config.toml`，权限设为 `600`。
3. 把配置中的 `no_tun` 改为 `false`。
4. 创建系统 unit：

```ini
[Unit]
Description=EasyTier P2P VPN
Documentation=https://easytier.cn/guide/network/config-file.html
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/easytier-core -c /etc/easytier/config.toml
Restart=on-failure
RestartSec=3

[Install]
WantedBy=multi-user.target
```

5. 启用：

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now easytier.service
sudo systemctl status --no-pager easytier.service
ip -brief address show
```

创建 TUN 需要 `CAP_NET_ADMIN`，普通用户即使 `/dev/net/tun` 权限是 `666` 也不够。不要把整个用户服务改成 root 运行作为“省事方案”；更合理的做法是只让这个专用系统服务以 root 启动。

## 9. 安全与网络边界

- `network_secret` 是网络准入密码。泄露后，别人可以尝试加入网络；应立即更换所有节点的密码并重启服务。
- 公共共享节点能看到连接的来源、目标和中继流量元数据。EasyTier 的加密保护载荷，但不能替代端到端应用的认证。
- 服务 unit 的 `--rpc-portal` 保持在 `127.0.0.1`，不要轻易改成 `0.0.0.0`；RPC 拥有管理能力。
- 本机监听 `11010/tcp` 和 `11010/udp`。如果机器直接暴露在公网，应在防火墙中只放行必要来源，或删除 `listeners` 改为只主动连接共享节点。
- 虚拟网段不能和现有路由重叠。当前 `10.144.144.0/24` 与这台机器的 `192.168.1.0/24`、Tailscale 的 `100.64.0.0/10` 不冲突；以后加网段前先看 `ip route`。
- 仓库只提交示例配置。真实的 `~/.config/easytier/config.toml` 已在 `.gitignore` 中排除。

## 10. 常见问题

### 10.1 服务启动失败

先看：

```bash
systemctl --user status --no-pager easytier.service
journalctl --user -u easytier.service -n 100 --no-pager
```

常见原因：

- 配置文件路径写错，或 `config.toml` 不存在。
- `11010` 已被其他程序占用：`ss -lntup | grep 11010`。
- `--rpc-portal` 端口被占用：换一个本机端口，并同步修改 unit 和 `easytier-cli -p`。
- 配置 TOML 语法错误：日志会指出行号和列号。

### 10.2 `easytier-cli` 提示连接失败

`easytier-cli` 默认连接 `127.0.0.1:15888`。检查服务是否在运行，以及 unit 中 `--rpc-portal` 是否与它一致：

```bash
ss -lntp | grep 15888
easytier-cli -p 127.0.0.1:15888 node
```

### 10.3 能看到 peer，但访问不了

先确认当前是否 `no_tun = true`：

```bash
grep -n 'no_tun' ~/.config/easytier/config.toml
```

无 TUN 模式下不能主动访问其他节点，这是预期行为。改用 TUN 模式，或配置 SOCKS5/端口转发。

同时检查：

- 两台节点的 `network_name` 和 `network_secret` 是否完全一致。
- 虚拟 IP 是否重复。
- 目标机器防火墙是否放行对应端口。
- 共享节点是否在线，日志里是否反复出现连接错误。

### 10.4 公共节点连不上

先用普通网络工具测试，不要只看 EasyTier 日志：

```bash
getent hosts 225284.xyz
getent hosts 183.230.36.171
timeout 4 bash -c '</dev/tcp/225284.xyz/11010' && echo ok
```

公共节点会下线、换 IP 或限制流量。长期使用建议自建共享节点，或在有公网 IP 的机器上配置 `listeners` 和 `mapped_listeners`，让其他节点直连。

### 10.5 需要全局出站

把某台有公网出口的节点设成 `enable_exit_node = true`，其他节点配置：

```toml
exit_nodes = ["10.144.144.2"]
```

这会让所有流量经过出口节点，配置前先确认出口节点有足够带宽、正确 NAT 和明确的隐私边界。家庭宽带运营商可能禁止此类转发。

## 11. 更新、停止与卸载

```bash
# 停止 / 重启 / 查看
systemctl --user stop easytier.service
systemctl --user restart easytier.service
systemctl --user status --no-pager easytier.service

# 取消开机自启
systemctl --user disable easytier.service

# 撤销 Stow 链接
cd ~/Projects/dotfiles
stow -d . -t ~ -D easytier

# 删除二进制和本地配置（配置里有网络密码，删除前确认不再需要）
rm -f ~/.local/bin/easytier-core ~/.local/bin/easytier-cli
rm -rf ~/.local/share/easytier ~/.config/easytier
```

更新时重新执行第 3 节，并同时替换两个二进制；不要只更新 `easytier-core` 而留下旧版 `easytier-cli`。

## 12. 复现清单

按顺序检查，任何一步失败都先在这里解决，不要继续往下猜：

1. `uname -m` 与发布包架构一致。
2. 下载包的 SHA256 等于本文固定值。
3. `easytier-core --version` 输出 `2.6.4`。
4. `~/.config/easytier/config.toml` 存在，权限为 `600`。
5. `network_name`、`network_secret`、`ipv4` 已按实际网络填写。
6. `systemctl --user status easytier.service` 为 `active (running)`。
7. `easytier-cli node` 能显示本机虚拟 IP。
8. 日志中至少有一个共享节点或直连节点连接成功。
9. 第二台设备使用相同网络名和密码，但不同虚拟 IP。
10. 需要主动访问虚拟 IP 时，已切换到 TUN 模式或配置了 SOCKS5/端口转发。

做到以上十步，这套 EasyTier 配置就是可复现、可排障、且没有把真实密码写进仓库的。
