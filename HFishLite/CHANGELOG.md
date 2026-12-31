# 变更记录

本文件记录 `HFishLite`（HFish 蜜罐（轻量版））的版本变更。格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，版本号遵循 [SemVer](https://semver.org/lang/zh-CN/)。本仓库自 1.0.9 起收录该应用，1.0.8 及更早版本的记录不在本文件中。

## [1.2.9] - 2026-12-31

### 变更

- **版本号与下载地址前缀改为内置固定、只读且与标签同行**：安装向导「安装包来源」与升级向导「目标版本」中，「HFish 版本号」（`3.3.6`）与「官方下载地址前缀」（`https://hfish.cn-bj.ufileos.com`）不再是可编辑的 `text` 字段，改为一行 `tips` 文案「标签：值」，只展示不可改、两项各自与标签同一行显示。平台向导字段类型仅有 `text / password / radio / checkbox / select / switch / tips`，无 `disabled` / `readonly` 与布局属性，`tips` 是唯一能同时满足「只读 + 同行」的形态；固定值同时写死在 `common.sh` 的 `HFISH_DEFAULT_VERSION` / `HFISH_DEFAULT_BASE`，向导即使被异常注入也无法改变实际下载目标。
- **删除本地安装包路径与离线包安装通道**：安装向导移除 `wizard_package_path` 字段及其提示，`hfish_install.sh` 删除 `resolve_local_package` 与「离线包优先」分支，`acquire_package` 改为「缓存复用 → 官方源/备用源联网下载」，缓存校验失败即删除重下；`require_commands` 中 `curl` / `wget` 均缺失时的提示改为只支持官方源联网下载，不再引导粘贴本地路径。
- **脚本与固定值对齐**：`common.sh` 的 `hfish_resolve_version()` / `hfish_resolve_base()` 直接返回内置固定值，诊断日志的 `wizard:` 行改为标注「固定」并去掉 `package_path`；两份 `common.sh`（`app/scripts`、`cmd/_shared`）保持逐字节一致。`cmd/install_init`、`cmd/upgrade_init` 删除本地包分支，参数校验与失败文案改为「内置 HFish 版本号 / 内置官方下载地址前缀不合法」。
- **多源回退保留**：`hfish_download_bases()` 仍按「`HFISH_BASE_URL` → 固定主源 → 官方备用源 1 → 官方备用源 2」去重回退，主源不可达时自动切换，全部失败才中止并逐源给出原因与 `install-debug.log` 位置。
- **向导文案重写**：安装须知改为「固定版本 3.3.6、按架构从官方源下载约 118MB 包、低权限用户运行、4433 / 4434、至少 1024MB 内存、NAS 需能访问 `hfish.cn-bj.ufileos.com`、下载中断即中止」；升级说明同步为「按内置固定版本从官方源获取，`config.toml` / 数据库 / 日志 / 蜜罐配置保留」。
- 回环 + 前置转发（4433 → 127.0.0.1:14433）、4434 节点通信、低端口蜜罐与卸载保留数据行为均不变。

### 验证

- 12 个脚本 `bash -n` 全部通过，失败 0；`python tools/check_wizard.py` 6 项通过、0 警告、0 失败（`wizard/install` 2 步 / 0 字段、`wizard/upgrade` 2 步 / 0 字段、`wizard/uninstall` 1 步 / 1 字段，`wizard/config` 未提供）。
- 脚本内已无 `wizard_hfish_version`、`wizard_download_base`、`wizard_package_path` 引用；两份 `common.sh` SHA256 一致。
- 包内 `META-INF/checksums.json` 19/19 一致；`manifest.checksum` 与 `app.tgz` MD5 一致（`e2d03c310f0b0983be5110c051006cbd`）；签名算法 `RSA-SHA256`；包内无 `__pycache__` / `.pyc`。
- 包内 `cmd/*` 与 `app.tgz` 内 `scripts/*.sh` 与源码逐字节一致，CRLF=0。
- 成品 `HFishLite1.2.9.fpk`，139,496 字节，SHA256 `8c952dbbb177660049076db8ae6e6b7e644e6cff17dbc96b0bd7193d7b35c1f3`。
- **待真机验证（阻塞）**：1.2.8 真机安装后启用失败，`hfish.log` 出现 `tgz.go:186: decompress copy err: unexpected EOF` 后 `signal: segmentation fault`，HFish 本体反复崩溃、14433 始终未监听，与转发/回环逻辑无关。需先重新获取官方 3.3.6 安装包并确认本体能正常启动，再验证 4433 为 `0.0.0.0:4433`（无 `*:4433`）、14433 为 `127.0.0.1:14433`。

## [1.2.8] - 2026-12-31

### 变更

- **管理台改为「回环 + 前置转发」形态**：1.2.7 把 `web_addr` 绑到本机默认路由网卡的 IPv4（如 `192.168.32.61:4433`），虽消除了 IPv6 暴露，但换 IP / DHCP 续租 / 多网卡 / 容器网桥 / 平台从其它地址探测时管理台会直接不可达，属设计缺陷。本版让 HFish 自身只绑回环 `127.0.0.1:14433`（`HFISH_WEB_INNER_PORT = HFISH_WEB_PORT + 10000`），对外 `4433` 由新增的包内 `scripts/hfish_forward.py` 前置转发进程绑 `0.0.0.0:4433` 提供。
- 结果：`ss -lnt` 上只有 IPv4 通配 `0.0.0.0:4433` 与 IPv4 回环 `127.0.0.1:14433`，不含任何 IPv6 监听；本机任意 IPv4 地址、`127.0.0.1`、多网卡、换 IP 均可访问管理台。
- `scripts/hfish_forward.py` 只用 Python 标准库（`socket.AF_INET`、多线程双向 pump、`TCP_NODELAY`、`SO_REUSEADDR`），支持 `--listen` / `--target` / `--pid-file`，收到 `SIGTERM` / `SIGINT` 时退出并清理 pid 文件；设备上已有常驻 `python3`，不新增依赖应用。
- `common.sh` 新增 `HFISH_WEB_INNER_PORT`、`HFISH_FORWARD_PID`、`HFISH_FORWARD_LOG`，以及 `hfish_web_forward_addr()`、`hfish_python_bin()`、`hfish_forward_script()`、`hfish_forward_pid()`、`hfish_forward_start()`、`hfish_forward_stop()`；`hfish_web_listen_addr()` 固定返回回环地址。
- `cmd/main` 托管转发进程生命周期：`start_app` 先等回环 `14433` 就绪再拉起对外转发（30 秒窗口），`stop_app` 先停转发再停 HFish，`status_app` 同时要求对外端口监听与转发 pid 存在，`preflight` 启动前回收遗留转发进程并分别检查对外 / 内部端口占用。
- 启动失败区分「HFish 回环未就绪」与「对外转发未就绪」，各自给出实际监听与日志路径（`forward.log` / `info.log` / `install-debug.log`）。
- `hfish_diag_ports()`、`hfish_diag_commands()`、`hfish_net_check.sh`、`cmd/config_callback`、`cmd/install_callback` 的端口快照、诊断与提示同步纳入内部端口与转发进程，文案统一为「回环 + 前置转发」口径。
- `api_addr` 与本机节点通信端口 `4434` 行为不变，内置节点上报地址仍为 `https://<本机 IPv4>:4434`。

### 验证

- 12 个生命周期脚本 `bash -n` 通过；`hfish_forward.py` 语法检查通过；两份 `common.sh` 逐字节一致（`3a57ed6f453f7cfac00723cb3a93c8645c9303e4cb2d8607f21d8c47670f74b4`）。
- `META-INF/checksums.json` 19/19 一致；`manifest.checksum` 与 `app.tgz` MD5 一致。
- 包内 `cmd/*` 与 `app.tgz` 内脚本与源码逐字节一致，CRLF=0，包内无 `__pycache__` 残留。
- 成品 `HFishLite1.2.8.fpk`，141,836 字节，SHA256 `f1af0136dcaef6b7de50c9f73d3d600908e241e6352227554cec067fdab49561`。
- **待真机验证**：需安装本版后确认 `ss -lnt` 中 4433 为 `0.0.0.0:4433`（无 `*:4433`）、14433 为 `127.0.0.1:14433`，从 `127.0.0.1` 与各本机 IPv4 访问管理台均正常，平台健康检查与内置节点上报正常，停止应用后 `forward.pid` 与 4433 均释放。

## [1.2.7] - 2026-12-30

### 变更

- **修复管理台 4433 仍暴露 v6 的问题**：1.2.6 写 `web_addr = "0.0.0.0:4433"` 时，HFish 把通配 host 归一成空 host（`server.log` 记作 `server[:4433]`），Go 用 `:4433` 建立 AF_INET6 双栈 socket，`ss -lnt` 显示 `*:4433`，与 `net.ipv6.bindv6only=0` 的内核默认值叠加后 v6 依然对外可达。本版 `hfish_web_listen_addr()` 的自动分支改取 `hfish_primary_ipv4()`，写出 `192.168.32.61:4433` 这类本机网卡 IPv4，只监听 IPv4。
- 管理台与节点通信口径统一：`web_addr`、`api_addr` 都取本机默认路由网卡的 IPv4，安装、启动、升级三个阶段取值一致；取不到本机 IPv4 时仍回退 `0.0.0.0:4433` / `0.0.0.0:4434`，并沿用内置节点自愈段校正 `clients.server_addr`。
- `cmd/main` 的 preflight 与启动失败提示同步为「本机网卡 IPv4 优先，`0.0.0.0:端口` 仍合法」的口径。

### 验证

- 7 个脚本 `bash -n` 通过；两份 `common.sh` 逐字节一致；`wizard/install` JSON 合法，包内无 `wizard/config`。
- `META-INF/checksums.json` 19/19 一致；`manifest.checksum` 与 `app.tgz` MD5 一致（`9a0350f6d7204a775d3d6afec064d6c4`）。
- 包内 `cmd/*` 与 `app.tgz` 内 `scripts/*.sh` 与源码逐字节一致，CRLF=0。
- 成品 `HFishLite1.2.7.fpk`，133,951 字节，SHA256 `631f13060ae15df0182d6d4bdda7f9466f4ce28fba6de1c12bc5da78ea70cb80`。
- **待真机验证**：设备上尚未安装本版。绑定具体 IPv4 后，若平台健康检查是从 `127.0.0.1` 探测 4433，会出现「端口有监听但平台判定不可用」，需要在真机确认后再发布。

## [1.2.6] - 2026-12-30

### 变更

- **修复更新后内置节点显示离线**：节点通信 `api_addr` 不再写 `0.0.0.0:4434`，改为绑定本机默认路由网卡的 IPv4（如 `192.168.32.61:4434`）。HFish 3.3.6 用 `https://127.0.0.1` 与 `api_addr` 拼内置节点上报地址，写通配地址会拼成 `127.0.10.0.0.0` 这类无法解析的主机，内置节点因此显示离线。
- 新增 `hfish_primary_ipv4()`：按 `ip -4 route get 1.1.1.1` → `ip -4 route show default` → 网卡 IPv4 列表的顺序取本机地址；取不到时才回退 `0.0.0.0:4434`。
- 内置节点上报地址期望值统一为 `https://<本机 IPv4>:4434`，安装、启动、升级三个阶段都会校正 `clients.server_addr`。
- **应用改为只监听 IPv4**：删除安装向导的「网络监听」步骤（含勾选框与两条提示）与应用设置中的网络开关；管理台 4433 绑定 IPv4 通配，节点通信 4434 绑定本机网卡 IPv4。
- 监听地址校验只接受 `IP:端口`、`:端口`、`0.0.0.0:端口` 三种形态，拒绝方括号与非本机地址；启动失败提示改为仅 IPv4 口径。
- 1.2.3–1.2.5 为内部迭代版本，未单独对外发布；本版在 1.2.5 基础上合并发布。

### 验证

- 7 个脚本 `bash -n` 全部通过；`wizard/install` JSON 合法；包内无 `wizard/config`。
- 包内 `META-INF/checksums.json` 19/19 一致；`manifest.checksum` 与 `app.tgz` MD5 一致（`98a5c546d137eeb376d5086766431253`）。
- 包内 `cmd/*` 与 `app.tgz` 内 `scripts/*.sh` 均与源码逐字节一致，CRLF 计数 0。
- 成品 `HFishLite1.2.6.fpk`，133,689 字节，SHA256 `6e15548c63c2f3e4142e72635e44f8c5f039cd9cc8ee8e190ffd49f2ac55a4e8`。

## [1.2.2] - 2026-12-30

### 变更

- **仅递增版本号并重新构建**：向导、脚本、界面文案与 1.2.1 完全一致（逐字节相同），`manifest.version` 由 `1.2.1` 递增为 `1.2.2`。
- **新增 `.gitattributes`**（`* text=auto eol=lf`）：此前仓库未固定换行，`core.autocrlf=true` 环境执行 `git restore` 后 `cmd/*`、`wizard/*`、`app/scripts/*.sh` 等 23 个文本文件被写成 CRLF，打出的首个 1.2.2 包（136,876 字节）在 fnOS 上会因 `bad interpreter` 无法执行；已将换行规范回 LF 重新出包，并锁定后续构建。
- 新增 `HFishLite1.2.2.fpk`（136,418 字节，SHA256 `ea8e52d68886eea17993ef6f183314bad97449c055f5b33a0900dbcd3fd0c25d`）。

### 验证

- `tools/check_wizard.py`：6 项通过、0 警告、0 失败（`version=1.2.2` 与 `changelog` 一致）。
- 包内 `checksums.json` 20/20 一致；`manifest.checksum` 与 `app.tgz` MD5 一致（`35689e3f9f3432a5b4cf170147452486`）；`META-INF` 三项签名完整。
- 与 1.2.1 逐文件比对：仅 `manifest`、`app.tgz`、`checksums.json`、`signature.json` 变化，其余文件字节一致。

## [1.2.1] - 2026-12-30

### 变更

- **卸载确认页同样处理**：`wizard_purge_data` 的 `label` 改为零宽占位，`options[0].label` 改为「同时删除 HFish 数据与配置（不可恢复）」，取消原「确定一并删除」副标题；`value` 仍为 `true`。
- **提示语同步**：「勾选「开启」后…」改为「勾选后…」，安装向导与应用设置页内不再出现「开启」二字。
- **更新说明去掉版本号规则**：`manifest.changelog` 删除「自 1.2.0 按「满 9 进 1」递增…」括号；`fnpack.json` 中 1.2.0、1.1.7、1.1.5、1.1.2 条目的同类括号一并清理。
- **递增版本号的原因**：早期 1.2.0（136,553 字节）安装须知仍含第 ③ 条按自动方式监听的固定说明，与定稿 1.2.0（136,657 字节）同号不同包，应用中心无法区分，故按「满 9 进 1」递增为 1.2.1。
- 新增 `HFishLite1.2.1.fpk`（136,740 字节，SHA256 `84759705dcc9749ffae712bc9546887d3558235b1bb58e2a9ec9c74d6c7b99f6`）。

### 验证

- `tools/check_wizard.py`：6 项通过、0 警告、0 失败（`version=1.2.1` 与 `changelog` 一致）。
- 包内 `wizard/install`、`wizard/config` 中地址配置类表述出现 0 次；`manifest.changelog` 不含「满 9 进 1」。
- 包内 `checksums.json` 20/20 逐文件 SHA256 一致；`manifest.checksum` 与 `app.tgz` MD5 一致（`35cdd5d6ac326fdffab91ff431f10eaf`）；`META-INF` 三项签名完整。

## [1.2.0] - 2026-12-30

### 变更

- **只读态单一状态**：应用设置只读态只显示当前状态一个标签（勾选「开启」/ 未勾选「关闭」），不再并列两个状态。
- **文案重写**：`wizard/config`、`wizard/install`、`wizard/uninstall` 的 `tips` 与 `manifest.desc`、`manifest.changelog` 全部按最新行为重述：勾选/不勾选的实际监听范围、4433 由本应用声明并检测、4434 由 HFish 自身监听需自行放行、低端口蜜罐「部分离线」属预期且主程序无 `setcap`。**应用介绍（`manifest.desc`）与安装须知不再出现「监听地址」相关表述**，安装向导全文该词出现 0 次；应用设置页也不再出现「监听地址」相关说明，向导与应用介绍中该词出现 0 次。
- **文档同步**：`src/README.md` 新增「0.14 1.2.0 变更要点」并修正 4.2 / 8 / 10 / 11 章的过时口径；根目录 `README.md` 的运行设置、版本历史、测试状态、安装包、校验与构建段落同步至 1.2.0。

### 验证

- `tools/check_wizard.py`：6 项通过、0 警告、0 失败（`install` 3 步 / 4 字段、`config` 1 步 / 1 字段、`uninstall` 1 步 / 1 字段、`upgrade` 2 步 / 2 字段、`manifest version` 与 `changelog` 一致、`desktop_uidir=ui` 存在）。
- 四个向导文件 `ConvertFrom-Json` 解析通过。
- `bash -n app/scripts/common.sh`、`bash -n cmd/_shared/common.sh` 返回 0。
- 未验证项：勾选框与标签是否真机同行、只读态是否只显示一个状态标签、平台是否接受汉字取值并持久化——均需安装后确认。

## [1.1.9] - 2026-12-30

### 变更

- **监听地址彻底固定为「自动（全部网卡）」**：`wizard/install` 删除 `wizard_bind_addr`（`select`）与 `wizard_bind_custom`（`text`），`wizard/config` 同步删除同一组字段；安装向导与应用设置均不再展示「监听地址」，也不提供手动填写。
- **脚本兜底保留**：`app/scripts/hfish_install.sh` 入口显式置 `wizard_bind_addr="auto"`、`wizard_bind_custom=""` 并记日志；`hfish_validate_bind`、`hfish_web_listen_addr`、`hfish_inject_bind_options` 与启动自愈逻辑保留，用于历史配置兼容。
- **提示改写**：安装须知第③条与运行设置说明统一为「监听地址固定、两处均不可改，需限定来源请用系统防火墙或上游安全策略」。
- 新增 `HFishLite1.1.9.fpk`（136,572 字节，SHA256 `f911009d1ad99d8af5d9a43a9d5284ff93753e4ae9a0cf24a1013a05f6cad314`）。

### 验证

- `tools/check_wizard.py` 6 项通过；`bash -n` 通过；包内 `checksums.json` 20/20 一致；`manifest.checksum` 与 `app.tgz` MD5 一致；签名与证书齐全。

## [1.1.8] - 2026-12-30

### 变更

- 新增 `HFishLite1.1.8.fpk`（136,855 字节，SHA256 `1e5fee115186fcd72da3939fafd73473f63692cb35ebb0be408a7323eae8723e`）。

## [1.1.7] - 2026-12-29

### 变更

- **安装侧兜底不变**：`app/scripts/hfish_install.sh` 的 `main` 入口继续显式置 `wizard_bind_addr="auto"`、`wizard_bind_custom=""` 并记日志，安装阶段监听地址恒为自动。
- **装后可改能力完整保留**：`wizard/config` 的完整下拉、`hfish_inject_bind_options` 网卡候选注入（安装/升级/保存/启动四时点）、手填 IPv4 校验与绑定具体网卡的回退自愈逻辑均未改动，本版只改安装向导的展示形态。
- **文案同步**：`manifest.desc` 与 `changelog` 改为「安装向导中仅展示唯一选项『自动（全部网卡）』、安装阶段不可更改，装后可在应用设置修改」；`app/scripts/common.sh` 相关注释同步说明 1.1.7 起该字段以单选项形式呈现。
- 新增安装包 `HFishLite1.1.7.fpk`（136,319 字节，SHA256 `f4b373daf8484b8e8bf672a5a3263e77b458d11bdc77584366dfcd3ba58d3451`）；1.1.6 归档为 `HFishLite_1.1.6_prev.fpk` 保留在构建目录，1.1.5 回滚包 `HFishLite_1.1.5_prev.fpk` 一并保留。

### 验证

- `bash -n`：`app/scripts` 的 4 个脚本与 `cmd/_shared/common.sh` 共 5 个全部通过。
- `tools/check_wizard.py`：install 3 步 / 5 字段（较 1.1.6 增加 `wizard_bind_addr`）、config 1 步 / 3 字段、uninstall 1 步 / 1 字段、upgrade 2 步 / 2 字段，6 项通过，0 项警告，0 项失败；`manifest version=1.1.7` 与 `changelog` 一致。
- 包内自检：`META-INF/checksums.json` 20 个条目逐文件校验全部一致；`manifest.checksum` 与包内 `app.tgz` 的 MD5 一致（`4de470c73bbdf367cb64910a8ec32c41`）；`META-INF` 含 `developer.crt` 与 `signature.json`（RSA-SHA256）。

## [1.1.6] - 2026-12-29

### 变更

- **替代说明改为只读提示**：原「监听地址」「手动填写」两条提示合并为一条：安装时固定为「自动（全部网卡）」、安装向导不提供修改，原因是安装向导不支持列出本机网卡；需要单网卡监听请在装后打开「应用设置 → 网络监听」选择本机网卡地址或手动填写该网卡 IPv4。未使用 `disabled` / `readonly` / 条件显隐——平台向导规范只支持 `text` / `password` / `radio` / `checkbox` / `select` / `switch` / `tips`，`rules` 仅 `required` / `min` / `max` / `len` / `pattern`，无置灰或条件显示能力，故以「不提供该字段」实现固定值。
- **安装侧兜底**：`app/scripts/hfish_install.sh` 的 `main` 入口显式置 `wizard_bind_addr="auto"`、`wizard_bind_custom=""` 并写入日志，避免平台残留旧向导变量影响安装行为；`hfish_opt_bind` 取值顺序仍为 `wizard_bind_addr` → 状态记录 `bind_addr` → `HFISH_DEFAULT_BIND`，安装阶段天然落在自动。
- **装后可改能力完整保留**：`wizard/config` 的「监听地址」下拉、`hfish_inject_bind_options` 的网卡候选注入（安装/升级/保存/启动四个时点）、手动填写 IPv4 校验与绑定具体网卡的回退自愈逻辑均未改动，本次只改「安装向导不再问」。
- 新增安装包 `HFishLite1.1.6.fpk`（136,379 字节，SHA256 `d30023b117b0f12097270457ba27f70578ba927c3672561deeb511924a338c83`）；1.1.5 归档为 `HFishLite_1.1.5_prev.fpk` 保留在构建目录；README 同步版本号与 0.12 节变更要点。

### 验证

- `bash -n`：`app/scripts/hfish_install.sh` 通过。
- `tools/check_wizard.py`：install 3 步 / 4 字段、config 1 步 / 3 字段、uninstall 1 步 / 1 字段、upgrade 2 步 / 2 字段，6 项通过，0 项警告，0 项失败；`manifest version=1.1.6` 与 `changelog` 首段一致。
- 包内自检：`META-INF/checksums.json` 20 个条目逐文件校验全部一致；`manifest.checksum` 与包内 `app.tgz` 的 MD5 一致（`89a9ea840ca5c5a717623f444b4c5038`）；`META-INF` 含 `developer.crt` 与 `signature.json`（RSA-SHA256）签名。
- 结构自检：包内 `wizard/install` 已无 `wizard_bind` 字段，`wizard/config` 仍含 `wizard_bind_addr` / `wizard_bind_custom`。

## [1.1.5] - 2026-12-29

### 变更

- **应用介绍（`manifest.desc`）**：删除「不内置 HFish 程序文件」「可填本地安装包绝对路径离线安装」「卸载保留数据与配置」三处描述，改为按实际行为表述（安装时按架构从官方地址下载并执行官方安装命令、管理台与业务进程以 `HFishLite` 用户运行、监听地址可选自动/网卡 IPv4/手动填写）。
- **网卡候选注入**：「监听地址」下拉的本机网卡候选改由安装、升级、保存设置、启动四个时点由 `hfish_inject_bind_options` 注入。
- **新增设备端自检脚本** `app/scripts/hfish_net_check.sh`：只读检查运行环境、网卡、`wizard/config` 结构、候选数与注入标记 `.bind_options`、`config.toml` 的 `web_addr` / `api_addr`、4433/4434 监听状态；逐项输出 `PASS` / `WARN` / `FAIL`，支持 `--json`，日志写 `/var/apps/HFishLite/var/net-check.log`，退出码 `0` PASS / `1` FAIL / `2` WARN，用于定位「监听地址下拉里没有我的网卡」断在哪一步。
- **新增打包前自检脚本** `tools/check_wizard.py`：校验 `wizard/install`、`wizard/config`、`wizard/uninstall`、`wizard/upgrade` 与 `manifest` 的结构、字段类型、`tips` 非空、版本号一致性与 `desktop_uidir` 存在。
- **卸载确认页**：提示拆短，不再承诺「默认保留 HFish 数据与配置」，改为「数据库、日志与蜜罐配置是否一并删除，由下方开关决定」。
- **网络监听步骤**：重复提示合并精简，控件与提示一一对应。
- **开关渲染**：全部 `switch` 控件保持平台默认渲染（胶囊开关、文字在左、开关在右、同一水平行）。平台 `switch` 左右顺序由客户端渲染决定，向导 JSON 无 `layout` / `order` / `align` / `controlPosition` 字段，应用侧无法改为控件在前；改用 `checkbox` 会变为勾选框样式，故不改。
- 新增安装包 `HFishLite/HFishLite1.1.5.fpk`（135,925 字节，SHA256 `3d908b9d6dbaebaf00d34758ee99feb707364c8b7ef49c590d3f8fad2a242c59`）；`fnpack.json` 的 `apps.HFishLite.releases` 新增 `1.1.5`、`desc` 与 manifest 同步；`preview_urls` 与预览图同步为 1.1.5（`preview_1_network.png` 替换为 1.1.5 定稿网络监听页，新增 `preview_2_uninstall.png` 卸载确认页），README 与 CHANGELOG 版本信息同步为 1.1.5，1.1.4 归档为 `HFishLite_1.1.4_prev.fpk` 保留在构建目录。

### 验证

- 生命周期脚本 `bash -n`：13 个脚本通过，失败 0。
- `tools/check_wizard.py`：6 项通过，0 项警告，0 项失败。
- 包内 `META-INF/checksums.json`：20 个条目逐文件校验全部一致，失败 0；`manifest` 的 `checksum` 与包内 `app.tgz` 的 MD5 一致（`2d049886950b8c42a05551c7624ef3f3`）；`META-INF` 3 项文件 `RSA-SHA256` 签名完整。

## [1.1.2] - 2026-12-29

### 变更

- 仅调整安装向导「安装包来源」页三条引导文案，字段、`rules`、`initValue` 与后端脚本均未改动：
  - 「HFish 版本号」提示改为说明「下载包名按 `hfish-<版本号>-linux-<架构>.tgz` 拼接」，保留默认 `3.3.6` 为已验证适配版本，明确只填三段数字、不带 v 前缀或后缀，版本不存在会 404 且失败地址见 `install-debug.log`。
  - 「官方下载地址前缀」提示明确按「前缀/包名」拼接下载地址、只写到目录层级、不带文件名或结尾斜杠，不可达时自动切换官方备用源，全部失败才中止。
  - 「本地安装包路径」提示参考应用中心「手动安装」口径说明离线包准备方式——手动安装只能选择 FPK 本身、选不到这个约 118MB 的官方包，须先用「文件管理」把包上传到 NAS 再粘贴绝对路径，并注明架构匹配（`x86_64` 用 `amd64`，`aarch64` 用 `arm64`）与留空、路径不存在或不可读时自动联网下载。

### 验证

- 与 1.1.1 归档包逐文件对比：仅 `wizard/install` 三行 `helpText` 不同，字段对象完全一致；`app.tgz` 内 8 个脚本哈希全部一致。
- 包结构与内容核验：116 项通过，失败 0；`manifest` 的 `checksum` 与包内 `app.tgz` 的 MD5 一致（`4ff5772cc0bf5917392dd0813b57eeb3`）；`META-INF` 3 项文件 `RSA-SHA256` 签名完整。
- 安装包 `HFishLite1.1.2.fpk`：134,132 字节，SHA256 `811f308579bf3d2208a83ce12e9b3f08e72b310977a22ec545cf135a5e7035d2`。

## [1.1.1] - 2026-12-29

### 变更

- 「安装包来源」精简全部字段说明并删除 `wizard_sha256` 字段，安装包完整性改由体积、可解压、目录结构、ELF 架构与官方 HTTPS 通道校验（`hfish_install.sh` 的 `verify_sha256` 与两份 `common.sh` 的诊断日志同步去掉该字段，删除后不报错、不阻断安装）。
- `wizard_package_path` 支持粘贴 NAS / 手机 / 电脑上传后的文件绝对路径，自动容错首尾空格、外层引号与 `file://` 前缀；填成目录时按版本与架构自动取名，路径无效或文件缺失回退联网下载。
- `wizard_bind_custom` 仅在 `wizard_bind_addr=custom` 时生效，其余取值在 `hfish_opt_bind` 中被明确忽略并记日志；`config_callback` 报错文案同步移除已删除的 `127.0.0.1` 静态候选提法。
- 升级向导同步精简说明并删除 `wizard_sha256`。

## [1.1.0] - 2026-12-29

### 变更

- 版本号规范化：飞牛应用版本号按 `主.次.修订` 三段式，本工程约定每段取值 `0`～`9`、满 9 进 1。历史版本曾出现 `1.0.10`、`1.0.11` 这类两位段位，本版统一回归一位段位，版本号由 `1.0.11` 修订为 `1.1.0`；后续 `1.1.9` 之后的下一个版本为 `1.2.0`。功能与脚本内容与 `1.0.11` 完全一致，仅 `manifest` 的 `version` / `changelog` 变化后重新签名。
- 删除「应用设置 → 运行设置 → 网络监听」的「监听地址」下拉中的 `127.0.0.1（仅本机访问）` 静态候选，现为「自动（全部网卡）」+ 本机各网卡 IPv4（带网卡名）+「手动填写网卡地址...」；`wizard/config` 静态选项与 `common.sh` 的 `hfish_write_bind_options` 注入脚本同步移除该项，需要仅本机访问时在手动填写项输入 `127.0.0.1`。后端校验逻辑不变（手动填写仍接受合法 IPv4）。
- 精简应用介绍与更新说明：`desc` 控制在 300 字以内，`changelog` 只保留当前版本一条，历史版本记录放在仓库文档中。
- 安装与升级向导每个参数字段补齐 `tips` 引导（用途、默认值含义、留空/填错后果）。
- 安装向导「安装须知」精简到 300 字以内，只保留下载安装、默认账号、运行身份、网络监听、低端口蜜罐与卸载保留数据等用户须知要点，删除实现层细节。

### 验证

- 生命周期脚本语法检查：13 个脚本 `bash -n` 全部通过（失败 0）。
- 包结构与内容核验：73 项通过，失败 0（含 manifest 版本号与段位口径、向导 JSON、字段 `tips`、文案长度口径、`app.tgz`、签名与 20 项 checksums 一致性）。
- `manifest` 的 `checksum` 与包内 `app.tgz` 的 MD5 一致（`4bc2d47152d8588ddee3c6429fa97ca1`）。
- 安装包 `HFishLite1.1.0.fpk`：133,327 字节，SHA256 `9b887918733bc9c656f1deabe3c490d3ffaff58e8c8495c0584ba230b1088b05`；`META-INF` 3 项文件 `RSA-SHA256` 签名完整（签名后未改动包体）。

## [1.0.9] - 2026-12-29

### 变更

- 「应用设置 → 运行设置 → 网络监听」文案精简：只保留功能说明与填写要求，管理台端口说明与低端口蜜罐说明合并为一条，页面文字由约 640 字压缩到约 200 字；删除 `config.toml` 写法、Go 双栈实现细节、`manifest` 元信息、`ss` / `curl` 验证命令等面向开发者的内容。
- 监听地址由输入框改为下拉选择（`wizard_bind_addr`，`select`）：默认「自动（全部网卡）」（`auto`），另含「127.0.0.1（仅本机访问）」、本机各网卡 IPv4（带网卡名）与「手动填写网卡地址...」（`custom`）兜底项。候选项在安装、升级、保存设置与每次启动时按当前网卡注入（`hfish_inject_bind_options`），注入失败只记 `warn` 日志并保留静态候选与手动填写，不阻断安装与启动。

### 修复

- 所选网卡地址在启动时已不在本机（网卡下线、DHCP 换址）时，自动回退「自动（全部网卡）」并写 `bind heal` 日志，落回退标记（`HFISH_BIND_FALLBACK_FILE`）防止平台重复注入旧地址；保存设置时清除标记并刷新候选。

### 说明

- `fnpack.json` 登记 `run_as` 为 `root`，与包内 `config/privilege` 的 `run-as` 一致：root 仅承担安装/卸载系统集成等特权步骤，管理台与业务进程以应用专属低权限用户 `HFishLite` 运行，启动前回收 root 残留并拒绝以 UID 0 启动。
- `api_addr` 恒为 `":4434"`，不随监听地址变化；HFish 3.3.6 用 `"https://127.0.0.1" + api_addr` 拼接内置节点上报地址，`api_addr` 带 host 会使内置节点永久离线。
- `manifest` 仅声明管理台端口 4433，节点通信 4434 由 HFish 自身监听；应用以非 root 用户运行，无法绑定 1024 以下端口，`Tomcat(80)`、`TCP(135)` 蜜罐保持启用但未监听成功，控制台显示「蜜罐部分离线」属预期。

### 验证

- 生命周期脚本语法检查：13 个脚本 `bash -n` 全部通过（失败 0）。
- 监听地址与自愈逻辑模拟：42 项通过，失败 0。
- 包结构与内容核验：126 项通过，失败 0；`manifest` 的 `checksum` 与包内 `app.tgz` 的 MD5 一致（`3af00f5f55444348996252ed9764bbe4`）。
- 安装包 `HFishLite1.0.9.fpk`：137,538 字节，SHA256 `5e1c57da6276acb4f6acf4af46b17cbfa78bf12fd4f5584979f200fd03132275`；`META-INF` 3 项文件 `RSA-SHA256` 签名完整。
