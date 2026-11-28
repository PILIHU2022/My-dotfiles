# Rime 云拼音（rime-cloud）

本仓库包含 [xiaobili/rime-cloud](https://github.com/xiaobili/rime-cloud) 的同步快照，
并作为独立 `rime` Stow 包部署。插件不固定上游 commit，而是跟随 `master` 最新提交；
仓库内保留的是最近一次同步后的可离线 Stow 文件。
插件在 librime 内工作，所以 fcitx5-rime、ibus-rime 以及其它 Rime 前端共用同一套配置。

## 1. 包内容

```text
rime/
└── .local/share/fcitx5/rime/
    ├── rime_ice.custom.yaml       # 雾凇拼音 + cloud_input 配置块
    ├── default.custom.yaml        # rime_ice 方案与每页 9 个候选
    ├── custom_phrase.txt
    ├── symbols_v.yaml
    └── lua/
        ├── cloud_input.lua
        └── cloud_input/
            ├── LICENSE
            ├── config.lua
            ├── http.lua
            ├── json.lua
            ├── log.lua
            ├── manager.lua
            ├── syllables.lua
            ├── util.lua
            └── providers/
                ├── baidu.lua
                └── sogou.lua
```

Rime 配置已从旧 `.local` 包拆到这里，目标路径仍是
`~/.local/share/fcitx5/rime`。不要同时把旧 `.local` 中的同名 Rime 文件再部署一次。

### 上游版本策略

`Scripts/update-rime-cloud` 会查询上游 `master` 当前 HEAD，按该提交下载源码并替换
`lua/cloud_input.lua`、`lua/cloud_input/` 与随包 LICENSE。脚本不写死版本号，
每次运行都会重新解析最新提交：

```bash
Scripts/update-rime-cloud --dry-run   # 只显示当前上游 HEAD
Scripts/update-rime-cloud             # 同步到最新提交
```

更新只改 vendored 插件文件，不会自动修改 `rime_ice.custom.yaml`；如果上游改变了
配置契约，需要人工合并。Stow 本身不联网，部署时始终使用仓库内最近同步的快照。

## 2. 依赖

Arch Linux：

```bash
sudo pacman -S --needed fcitx5 fcitx5-rime librime rime-ice-git curl
```

`librime-lua` 必须可用。纯 Lua 版本通过 `curl` 子进程访问云接口，不要求 gcc 或
libcurl 开发头文件；本仓库没有提交与机器/Lua ABI 绑定的 `cloud_http.so`。

## 3. Stow 部署（自动安装）

使用仓库根目录的 `stow` 包装器：

```bash
cd ~/Projects/dotfiles

./stow -d . -t ~ -n -v rime   # 预览
./stow -d . -t ~ rime         # 建链接，并自动运行部署脚本
```

包装器先调用真正的 GNU Stow；只有命令成功、不是 `--simulate`、且参数里包含
`rime` 包时，才执行：

```bash
Scripts/rime-cloud-install --target ~
```

包装器还会自动补上 `--no-folding`。Rime 会在用户目录生成 `build/`、用户词典和
日志；如果 `~/.local/share/fcitx5/rime` 不存在而 Stow 折叠整个目录，这些运行时
数据会被写进仓库。

安装脚本会验证软链确实来自本仓库的 `rime` 包，检查配置里的 managed block，
然后运行：

```bash
rime_deployer --build ~/.local/share/fcitx5/rime /usr/share/rime-data
```

如果 fcitx5 正在运行，还会执行 `fcitx5-remote -r` 重载 Rime。

### 直接用 GNU Stow

GNU Stow 2.4.1 没有 post-stow hook，无法在 `/usr/bin/stow` 进程内注册安装命令。
直接运行系统 stow 时，文件仍会完整部署，但需要手动补一次部署：

```bash
/usr/bin/stow -d . -t ~ --no-folding rime
Scripts/rime-cloud-install --target ~
```

如果希望本仓库的包装器生效，也可以把它放到 `PATH` 前面，但更推荐显式执行
`./stow`，避免全局覆盖系统的 stow 行为。

### 与上游 install.sh 的差异

上游 `install.sh` 会复制 Lua 文件并重写 `rime_ice.custom.yaml`。在 Stow 管理的
目标目录里，这些路径是软链，直接运行上游脚本破坏软链并反向修改仓库文件。因此
本仓库把同样的文件与配置块做成声明式包；自动安装步骤只做部署和重载，不复制、
不改写 Stow 软链。

## 4. 使用

1. 确认 fcitx5 正在运行，并切换到 `rime`。
2. 输入拼音。`🔥百` / `🔥搜` 是云端正向匹配的热门词，`✨百` / `✨搜` 是缩写或联想补全。
3. 组字时按 `Ctrl+t` 强制立即查询云候选。
4. 若刚部署完当前窗口没有反应，重启 fcitx5 或重新切换一次输入法。

配置块位于 `rime/.local/share/fcitx5/rime/rime_ice.custom.yaml` 的
`cloud_input:` 下。常用项：

| 配置 | 默认 | 说明 |
| --- | --- | --- |
| `provider` | `auto` | `auto` / `sogou` / `baidu` |
| `auto_hotword` | `true` | 自动补充热门词 |
| `auto_completion` | `true` | 自动联想补全 |
| `auto_wait_ms` | `160` | 自动模式最多等待云端的毫秒数 |
| `max_auto_waits` | `2` | 每次组字最多阻塞等待几次 |
| `trigger_key` | `Control+t` | 手动查询云候选 |
| `pinyin_mode` | `raw` | 全拼用 `raw`；双拼用 `hints` |
| `sogou_ips` | 公开 IP | 搜狗域名被污染时直连；`""` 用系统 DNS，`doh` 用 Cloudflare DoH |

只保留手动云输入：

```yaml
  cloud_input:
    auto_hotword: false
    auto_completion: false
```

双拼用户：

```yaml
  cloud_input:
    pinyin_mode: hints
```

修改配置后重新执行：

```bash
./stow -d . -t ~ --restow rime
```

## 5. 隐私边界

插件只把当前组字的拼音字母发送给搜狗/百度云接口，不发送已上屏文字、按键历史或
文件内容。开启 `debug: true` 后日志写入 Rime 用户目录的 `cloud_input.log`，可能
包含查询拼音与候选词；不需要时保持默认关闭。云端接口是非官方接口，可能失效；
失败时插件静默放弃，不影响本地输入。

## 6. 排障

```bash
# 检查部署文件
readlink -f ~/.local/share/fcitx5/rime/lua/cloud_input.lua

# 手动重新部署
Scripts/rime-cloud-install --target ~

# 看 Rime 是否加载插件；先临时把 cloud_input/debug 改成 true
tail -n 80 ~/.local/share/fcitx5/rime/cloud_input.log

# 检查网络与 URL 编码
curl -I 'https://olimenew.baidu.com/'
```

如果 `rime_deployer` 不存在，先安装 `librime`/`fcitx5-rime`；安装脚本会给出警告，
但不会让已经成功的 Stow 操作失败。

## 7. 回滚

```bash
./stow -d . -t ~ -D rime
```

`-D` 只删除指向本包的软链；Rime 运行时生成的 `build/`、用户词典和
`cloud_input.log` 需要自行清理。回滚后重启 fcitx5 或再部署一次 Rime。
