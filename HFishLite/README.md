# HFish 蜜罐（轻量版）（`HFishLite`）

把微步在线 HFish 威胁情报蜜罐集群管理系统（3.3.6）封装为飞牛 fnOS 应用。安装时按设备 CPU 架构从 HFish 官方分发地址获取官方安装包，并执行官方安装命令完成部署；管理台与业务 API 以应用专属低权限用户 `HFishLite` 运行（root 仅用于安装/卸载等系统集成步骤，服务进程不以 UID 0 启动）。适用于自有网络或已获书面授权场景的防护与安全测试。

## 应用信息

| 项目 | 值 |
| --- | --- |
| 应用标识 `appname` | `HFishLite` |
| 当前版本 | 1.2.9 |
| 架构 | `all`（安装时按 `uname -m` 取官方 `linux-amd64` 或 `linux-arm64` 安装包） |
| 服务端口 | 4433（Web 管理台，HTTPS，对外由前置转发进程监听 `0.0.0.0:4433`）；4434（节点通信，由 HFish 自身监听，`manifest` 不声明）；两者均只监听 IPv4，HFish 自身只绑回环 `127.0.0.1:14433` |
| 运行身份 | `run-as=root`（仅安装/卸载系统集成等特权步骤，与包内 `config/privilege` 一致）；管理台与业务进程以应用专属低权限用户 `HFishLite` 运行，启动前回收 root 残留并拒绝以 UID 0 启动 |
| 数据目录 | `/var/apps/HFishLite/var/hfish`，软链接到 `/usr/share/hfish` |
| 最低系统版本 | `1.1.3` |
| 桌面入口 | HTTPS 直连 `https://<NAS 地址>:4433/web/`（不接入飞牛统一网关） |
| 安装包 | `HFishLite1.2.9.fpk`，139,496 字节；SHA256 `8c952dbbb177660049076db8ae6e6b7e644e6cff17dbc96b0bd7193d7b35c1f3` |

## 安装包来源（1.2.9 起）

- HFish 版本号（`3.3.6`）与官方下载地址前缀（`https://hfish.cn-bj.ufileos.com`）由应用内置，安装与升级向导**只做只读展示、不提供输入框**，两项各自与标签同一行显示，用户无法修改。
- 平台向导字段类型只有 `text / password / radio / checkbox / select / switch / tips`，没有 `disabled` / `readonly` / 布局属性，因此「不可修改 + 与标签同行」用一行 `tips` 实现，固定值同时写死在 `common.sh`（`HFISH_DEFAULT_VERSION` / `HFISH_DEFAULT_BASE`）。
- 「本地安装包路径」（原 `wizard_package_path`）输入项已删除，离线包安装通道一并移除：安装与升级只从官方源下载，主源不可达时自动回退官方备用源（`hfish.cn-sh2.ufileos.com`、`hfish-1253374531.cos.ap-shanghai.myqcloud.com`），全部失败才中止并给出逐源原因。

## 网络监听（1.2.8 起）

- 应用只监听 IPv4：`ss -lnt` 上只有 IPv4 通配（`0.0.0.0:4433`）与 IPv4 回环（`127.0.0.1:14433`），不含任何 IPv6 监听。
- 管理台分两段：HFish 自身只绑回环 `127.0.0.1:14433`（`web_addr`），对外 `4433` 由包内 `scripts/hfish_forward.py` 前置转发进程绑 `0.0.0.0:4433` 提供。
- 这样同时满足「只监听 IPv4」与「任意 IPv4 地址可达」：本机任意网卡地址、`127.0.0.1`、多网卡、换 IP / DHCP 续租、容器网桥、平台健康检查都能访问管理台，不存在 1.2.7 绑死某块网卡后换址即不可达的问题。
- 转发进程与 HFish 使用同一个专属低权限用户，由 `cmd/main` 托管：先等回环端口就绪再开对外入口，停止时先关对外入口再停后端；异常退出遗留的转发进程在启动前自动回收。
- 安装向导与应用设置均不提供网络开关。
- `api_addr` 取本机默认路由网卡 IPv4 是内置节点的要求：HFish 用 `https://127.0.0.1` 与 `api_addr` 拼内置节点上报地址，写 `0.0.0.0` 会拼成 `127.0.10.0.0.0` 这类无法解析的主机，节点显示离线。
- 期望上报地址统一为 `https://<本机 IPv4>:4434`，安装、启动、升级三个阶段都会校正内置节点的 `server_addr`。

## 安装后

1. 从飞牛桌面打开「HFish 蜜罐」，或在浏览器访问 `https://<NAS 地址>:4433/web/`（自签证书需在浏览器确认例外）。
2. 默认账号 `admin`，默认密码 `HFish2021`，首次登录后请立即修改。
3. 节点通信使用 4434 端口。`manifest` 仅声明管理台 4433，4434 由 HFish 自身监听，若需从外部访问请在系统防火墙中放行。
4. 安装阶段默认联网下载官方安装包；也可在安装向导「安装包来源」填本地包绝对路径（须先用「文件管理」把官方包上传到 NAS，再粘贴路径，架构需匹配）。下载或本地包失败时按原因分类（域名解析、证书校验、HTTP 状态、超时、体积、目录结构、ELF 架构等）写入 `/var/apps/HFishLite/var/install-debug.log`，并自动回退备用下载源与 `wget` 通道。

## 运行设置（应用设置 → 运行设置 → 网络监听）

页面只有一个步骤「网络监听」，只有一项可控字段，另有 3 条说明。

| 字段 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |

呈现与行为：

- **同行**：勾选框与其标签处于同一行，不再出现「标签独占一行、控件另起一行」。安装向导「网络监听」步骤与本页形态一致。
- **只读态单一状态**：应用设置只读态只显示当前状态一个标签——勾选显示「开启」，未勾选显示「关闭」，不再并列两个状态。标签样式的亮/灰由客户端渲染决定，应用侧无颜色字段。
- **监听地址固定**：管理台 `web_addr` 恒为回环 `127.0.0.1:14433`，对外 `4433` 由前置转发进程提供；安装向导与本页均不展示该字段，也不提供手动填写。需要限定访问来源请用系统防火墙或上游安全策略。
- **端口固定**：管理台 4433（`manifest.service_port` 声明并检测），节点通信 4434（由 HFish 自身监听，需从外部访问请在防火墙放行）。

补充（实现约束，不随界面变化）：

- 节点通信地址 `api_addr` 恒为本机默认路由网卡的 IPv4（`<IP>:4434`）：HFish 3.3.6 用 `"https://127.0.0.1" + api_addr` 拼接内置节点上报与登录地址，写成 `0.0.0.0` 会拼出无法解析的地址导致内置节点永久离线，故不随任何选项变化。
- `hfish_validate_bind`、`hfish_inject_bind_options` 与启动自愈等逻辑保留在代码中作为兜底，1.1.9 起不再参与界面展示。

## 低端口蜜罐与「蜜罐部分离线」

服务进程以非 root 用户运行，无法绑定 1024 以下端口。HFish 自带的 `Tomcat(80)`、`TCP(135)` 蜜罐保持启用但不会监听成功，控制台会显示「蜜罐部分离线」，**属预期现象**：请关闭这两个蜜罐或改用高位端口。应用不申请任何文件能力（不使用 `setcap`），不通过提权方式绑定低端口。

## 版本历史

- 1.2.9（2026-12-31）：安装/升级向导的「HFish 版本号」与「官方下载地址前缀」改为内置固定值、只读同行展示；删除「本地安装包路径」及其离线包安装通道
  - `wizard/install`、`wizard/upgrade` 两个字段由 `text` 改为一行 `tips`（`HFish 版本号：3.3.6`、`官方下载地址前缀：https://hfish.cn-bj.ufileos.com`），字段与 `rules` 一并删除，向导不再产出 `wizard_hfish_version` / `wizard_download_base` / `wizard_package_path`。
  - `common.sh` 的 `hfish_resolve_version` / `hfish_resolve_base` 改为直接返回 `HFISH_DEFAULT_VERSION` / `HFISH_DEFAULT_BASE`，两份 `common.sh` 保持逐字节一致；诊断日志中的向导字段改为固定值标注。
  - `hfish_install.sh` 删除 `resolve_local_package` 与「离线包优先」分支，`acquire_package` 改为「缓存复用 → 官方源/备用源联网下载」；`cmd/install_init`、`cmd/upgrade_init` 同步删除本地包校验并改用固定值文案。
  - `manifest` 升级到 `1.2.9`，`desc` 与 `changelog` 同步；成品 `HFishLite1.2.9.fpk`，139,496 字节，SHA256 `8c952dbbb177660049076db8ae6e6b7e644e6cff17dbc96b0bd7193d7b35c1f3`。
- 1.2.8（2026-12-31）：管理台改为「回环 + 前置转发」，同时满足只监听 IPv4 与全部 IPv4 地址可达；新增 `scripts/hfish_forward.py` 前置转发进程；启动、停止、状态三处托管转发进程

### 1.2.2（2026-12-30）

- 内容与 1.2.1 完全一致（逐字节相同），仅递增版本号并重新构建、重新签名，用于区分 1.2.1 的构建产物。
- 新增 `.gitattributes`（`* text=auto eol=lf`）锁定源码换行：此前 `core.autocrlf=true` 环境执行 `git restore` 后脚本会被写成 CRLF，包在 fnOS 上会因 `bad interpreter` 无法执行。
- 新增 `HFishLite1.2.2.fpk`（136,418 字节，SHA256 `ea8e52d68886eea17993ef6f183314bad97449c055f5b33a0900dbcd3fd0c25d`）。

### 1.2.1（2026-12-30）

- 内容与 1.2.0 定稿一致，仅递增版本号以区分早期同号旧包：早期 `HFishLite1.2.0.fpk`（136,553 字节，SHA256 `3601617a…52eb3`）安装须知「安装要点」仍保留第 ③ 条按自动方式监听的固定说明，定稿 1.2.0 与 1.2.1 均已删除。
- 安装须知「安装要点」只保留存储空间与安装包来源两条；安装向导、应用设置与应用介绍中的地址配置说明已全部移除。
- 新增 `HFishLite1.2.1.fpk`（136,740 字节，SHA256 `84759705dcc9749ffae712bc9546887d3558235b1bb58e2a9ec9c74d6c7b99f6`）。

### 1.2.0（2026-12-30）
- **只读态单一状态**：应用设置只读态只显示当前状态一个标签，勾选为「开启」、未勾选为「关闭」。
- **文案重写**：向导 `tips` 与 `manifest.desc` / `changelog` 按最新行为重述监听范围、固定端口与 4434 放行、监听地址固定「自动（全部网卡）」、低端口蜜罐「部分离线」属预期。

### 1.1.9（2026-12-30）
- **监听地址彻底固定为「自动（全部网卡）」**：`wizard/install` 删除 `wizard_bind_addr` 下拉与 `wizard_bind_custom` 输入，`wizard/config` 同步删除同一组字段，安装向导与应用设置均不再出现「监听地址」。
- **脚本兜底保留**：`hfish_install.sh` 入口显式置 `wizard_bind_addr="auto"`、`wizard_bind_custom=""` 并记日志；`hfish_validate_bind` 等校验函数与网卡候选注入保留在代码中，作为历史配置兼容与自愈链路。
- **提示改写**：安装须知与运行设置说明改为「监听地址固定、两处均不可改，需要限定来源请用防火墙或上游策略」。
- 新增 `HFishLite1.1.9.fpk`（136,572 字节，SHA256 `f911009d1ad99d8af5d9a43a9d5284ff93753e4ae9a0cf24a1013a05f6cad314`），包内校验 20/20、`manifest.checksum` 与 `app.tgz` MD5 一致。

### 1.1.8（2026-12-30）
- 新增 `HFishLite1.1.8.fpk`（136,855 字节，SHA256 `1e5fee115186fcd72da3939fafd73473f63692cb35ebb0be408a7323eae8723e`）。

### 1.1.7（2026-12-29）

安装向导「网络监听」按真机反馈校正展示形态：

- **恢复「监听地址」字段**：样式与「应用设置 → 网络监听」一致（下拉），但 `options` 只有唯一一项「自动（全部网卡）」、`initValue=auto`，安装阶段不存在其它可选值，等同于固定自动且不可更改。
- **后端未改**：安装脚本入口继续兜底 `wizard_bind_addr=auto`；`wizard/config` 完整下拉、网卡候选注入与启动自愈逻辑保持不变。
- 新增 `HFishLite1.1.7.fpk`（136,319 字节），1.1.6 归档为 `HFishLite_1.1.6_prev.fpk`。

### 1.1.6（2026-12-29）

安装阶段监听地址固定为「自动（全部网卡）」，安装向导不再询问监听地址：

- 安装脚本 `main` 入口显式置 `wizard_bind_addr="auto"`、`wizard_bind_custom=""` 并记日志，避免平台残留旧向导变量影响安装行为。
- 装后可改能力保留：`wizard/config` 下拉、网卡候选注入、手填 IPv4 校验与回退自愈均未改动。

### 1.1.5（2026-12-29）

应用介绍按实际行为重述，向导提示精简，并新增两套自检脚本：

- **应用介绍（`desc`）**：删除「不内置 HFish 程序文件」「可填本地安装包绝对路径离线安装」「卸载保留数据与配置」三处描述，改为按实际行为表述。
- **网卡候选注入**：「监听地址」下拉的本机网卡候选改由安装、升级、保存设置、启动四个时点由后端注入（`hfish_inject_bind_options`），此前只覆盖其中部分时点。
- **网络监听自检**：新增 `scripts/hfish_net_check.sh`，可在设备上直接执行，逐项检查运行环境、网卡、`wizard/config`、候选数与注入标记 `.bind_options`、`config.toml` 的 `web_addr` / `api_addr` 与 4433/4434 监听状态，输出 `PASS` / `WARN` / `FAIL` 并支持 `--json`，日志写入 `/var/apps/HFishLite/var/net-check.log`，用于定位「下拉里没有我的网卡」断在哪一步。
- **打包前自检**：新增 `tools/check_wizard.py`，校验四个向导文件（`install` / `config` / `uninstall` / `upgrade`）的结构、字段类型、`tips` 非空与 `manifest` 版本号一致性、`desktop_uidir` 存在。
- **卸载确认页**：提示拆短，不再承诺「默认保留 HFish 数据与配置」，保留或删除由「同时删除 HFish 数据与配置」开关决定。
- **网络监听提示**：重复提示合并精简，控件与提示一一对应。
- **开关渲染**：全部 `switch` 控件保持平台默认渲染（胶囊开关、文字在左、开关在右、同一水平行）。平台 `switch` 左右顺序由客户端渲染决定，向导 JSON 无 `layout` / `order` / `align` / `controlPosition` 等字段，应用侧无法改为「控件在前」；若改用 `checkbox` 会成为勾选框样式，故不改。

### 1.1.2（2026-12-29）

仅调整安装向导「安装包来源」页三条引导文案，字段、`rules`、`initValue` 与后端脚本均未改动：

- **HFish 版本号提示**：改为说明「下载包名按 `hfish-<版本号>-linux-<架构>.tgz` 拼接」，保留默认 `3.3.6` 为已验证适配版本，明确只填三段数字、不带 v 前缀或后缀，版本不存在会 404 且失败地址见 `install-debug.log`。
- **官方下载地址前缀提示**：明确按「前缀/包名」拼接下载地址、只写到目录层级、不带文件名或结尾斜杠，不可达时自动切换官方备用源，全部失败才中止。
- **本地安装包路径提示**：参考应用中心「手动安装」口径说明离线包准备方式——手动安装只能选择 FPK 本身、选不到这个约 118MB 的官方包，须先用「文件管理」把包上传到 NAS 再粘贴绝对路径，并注明架构匹配（`x86_64` 用 `amd64`，`aarch64` 用 `arm64`）与留空、路径不存在或不可读时自动联网下载。

### 1.1.1（2026-12-29）

安装向导与运行设置优化：

- 「安装包来源」精简全部字段说明并删除 `wizard_sha256` 字段，安装包完整性改由体积、可解压、目录结构、ELF 架构与官方 HTTPS 通道校验；`hfish_install.sh` 的 `verify_sha256` 与两份 `common.sh` 的诊断日志同步去掉该字段。
- `wizard_package_path` 支持粘贴 NAS / 手机 / 电脑上传后的文件绝对路径，自动容错首尾空格、外层引号与 `file://` 前缀；填成目录时按版本与架构自动取名，路径无效或文件缺失回退联网下载。
- `wizard_bind_custom` 仅在 `wizard_bind_addr=custom` 时生效，其余取值在 `hfish_opt_bind` 中被明确忽略并记日志。
- 升级向导同步精简说明并删除 `wizard_sha256`。

### 1.1.0（2026-12-29）

版本号规范化，内容与 1.0.11 一致：

- **版本号规则**：飞牛应用版本号按 `主.次.修订` 三段式，本工程约定每段取值 `0`～`9`、满 9 进 1。历史版本曾出现 `1.0.10`、`1.0.11` 这类两位段位，本版统一回归一位段位：`1.0.9` → `1.1.0`；后续 `1.1.9` 之后的下一个版本为 `1.2.0`。
- 删除「监听地址」下拉中的 `127.0.0.1（仅本机访问）` 静态候选，现为「自动（全部网卡）」+ 本机各网卡 IPv4 +「手动填写网卡地址...」；`wizard/config` 静态选项与 `common.sh` 的注入脚本同步移除该项，后端地址校验逻辑不变（手动填写仍接受合法 IPv4）。
- 精简应用介绍与更新说明：`desc` 控制在 300 字以内，`changelog` 只保留当前版本一条。
- 安装与升级向导每个参数字段补齐 `tips` 引导（用途、默认值含义、留空/填错后果）。
- 安装向导「安装须知」精简到 300 字以内，只保留下载安装、默认账号、运行身份、网络监听、低端口蜜罐与卸载保留数据等用户须知要点，删除实现层细节。
- 功能逻辑、脚本与 `app.tgz` 内容与 1.0.11 完全一致，仅 `manifest` 的 `version` / `changelog` 变化后重新签名。

### 1.0.9（2026-12-29）

精简「运行设置」页面并把监听地址改为下拉：

- 文案只保留功能说明与填写要求，管理台端口说明与低端口蜜罐说明合并为一条，页面文字由约 640 字压缩到约 200 字；删除 `config.toml` 写法、Go 双栈实现细节、`manifest` 元信息、`ss` / `curl` 验证命令等面向开发者的内容。
- 监听地址由输入框改为下拉，默认「自动（全部网卡）」，另含「仅本机 127.0.0.1」、本机各网卡 IPv4（带网卡名）与「手动填写网卡地址…」兜底项；手动值走新增 `wizard_bind_custom`，仅接受 IPv4 且不允许带端口。
- 启动自愈：所选网卡地址已不在本机时自动回退「自动（全部网卡）」并写 `bind heal` 日志、落回退标记；保存设置时清除标记并刷新候选。

本仓库自 1.0.9 起收录该应用，1.0.8 及更早版本未在仓库中提供安装包。

## 测试状态（1.2.9）
| 验证项 | 结果 |
| --- | --- |
| 生命周期脚本语法检查（`bash -n`） | 通过，失败 0（12 个脚本） |
| 打包前自检 `tools/check_wizard.py` | 6 项通过，0 项警告，0 项失败（`install` 2 步 / 0 字段、`upgrade` 2 步 / 0 字段、`uninstall` 1 步 / 1 字段、`wizard/config` 未提供） |
| 向导字段残留检查 | 脚本内已无 `wizard_hfish_version`、`wizard_download_base`、`wizard_package_path` 引用 |
| 向导 JSON 合法性 | 4 个文件均可解析 |
| 包内 `META-INF/checksums.json` 逐文件校验 | 19/19 一致 |
| `manifest` 与包体一致性 | `checksum` = `app.tgz` MD5 |
| 签名完整性 | `META-INF` 3 个文件（`checksums.json`、`developer.crt`、`signature.json`），`RSA-SHA256` |
| 真机验证 | **未完成（阻塞）**：1.2.8 真机安装后启用失败，`hfish.log` 为 `tgz.go:186: decompress copy err: unexpected EOF` 后 `signal: segmentation fault`，HFish 本体反复崩溃无法监听 14433，与本包转发/回环逻辑无关；1.2.9 需在重新获取官方 3.3.6 安装包、确认本体可正常启动后，再验证 `ss -lnt` 中 4433 为 `0.0.0.0:4433`（无 `*:4433`）、14433 为 `127.0.0.1:14433` |

## 安装包
| 文件 | 大小 | SHA256 |
| --- | --- | --- |
| `HFishLite1.2.9.fpk` | 139,496 字节 | `8c952dbbb177660049076db8ae6e6b7e644e6cff17dbc96b0bd7193d7b35c1f3` |
| `HFishLite1.2.8.fpk` | 141,836 字节 | `f1af0136dcaef6b7de50c9f73d3d600908e241e6352227554cec067fdab49561` |
| `HFishLite1.2.2.fpk` | 136,418 字节 | `ea8e52d68886eea17993ef6f183314bad97449c055f5b33a0900dbcd3fd0c25d` |
| `HFishLite1.2.1.fpk` | 136,740 字节 | `84759705dcc9749ffae712bc9546887d3558235b1bb58e2a9ec9c74d6c7b99f6` |
| `HFishLite1.2.0.fpk` | 136,657 字节 | `e5d5dfb51f65084ff463472a9178c5e7f36a2d7f8cb30b647416d923287c009f` |

> 1.2.9 之前各包保留在构建目录，可用于回滚：`HFishLite1.1.9.fpk`（136,572 字节）、`HFishLite1.1.8.fpk`（136,855 字节）、`HFishLite1.1.7.fpk`（136,319 字节）。

## 校验

- 使用上传证书 `developer.crt`（`CN=fnOS Development: dev_aecd7fd6fb (2135577404), OU=P1, O=fnOS`，签发者 `fnOS App Center CA`）签名，`META-INF/signature.json` 算法 `RSA-SHA256`，证书 SHA256 `7634a2937b7b460162d9cc03919f8e5cb357e1b4b4c391ee6c70df3aa4e4a70e`（与 `HFish` 应用同一开发者证书）。
- `manifest` 的 `checksum` 与包内 `app.tgz` 的 MD5 一致（1.2.9 为 `e2d03c310f0b0983be5110c051006cbd`）。
- 包内 `app.tgz` 顶层为 `config`、`scripts`、`ui`，不含统一网关文件。
- `manifest` 关键字段：`appname=HFishLite`、`version=1.2.9`、`service_port=4433`、`os_min_version=1.1.3`、`platform=all`、`checkport=true`、`ctl_stop=true`、`disable_authorization_path=true`。

## 源码

FPK 构建源码位于 [`src/`](src/)，目录布局与官方 `fnpack` 标准一致：`manifest`、`ICON.PNG`、`ICON_256.PNG`、`cmd/`、`config/`、`wizard/` 在包根，运行文件归入 `app/`（`app/scripts`、`app/ui`）。

`tools/` 为不随包发布的打包前工具：`tools/check_wizard.py` 校验四个向导文件的结构、字段类型、`tips` 非空与 `manifest` 版本号一致性，构建前执行 `python tools/check_wizard.py`，输出 `PASS` / `WARN` / `FAIL`。设备侧网络自检脚本 `app/scripts/hfish_net_check.sh` 随包发布，部署后可直接在 NAS 上执行排障。构建与调试说明见 [`src/README.md`](src/README.md)。

## 构建

```text
fnpack build          # 输出 HFishLite.fpk，随后按版本号重命名为 HFishLite1.2.9.fpk
```

打包成功后不得再修改包内文件；应用内容变化必须递增版本并重新构建。

## 免责与授权

HFish 为微步在线（ThreatBook）出品的蜜罐产品，本包是在飞牛 fnOS 上的独立封装版本，与微步在线无隶属或背书关系。安装时获取的 HFish 程序版权归微步在线所有。请仅用于自有网络或已获书面授权的防护与安全测试，严禁用于任何非法用途；分发与使用前请自行确认符合 HFish 官方许可条款与当地法律法规。
