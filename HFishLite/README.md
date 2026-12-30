# HFish 蜜罐（轻量版）（`HFishLite`）

把微步在线 HFish 威胁情报蜜罐集群管理系统（3.3.6）封装为飞牛 fnOS 应用。安装时按设备 CPU 架构从 HFish 官方分发地址获取官方安装包，并执行官方安装命令完成部署；管理台与业务 API 以应用专属低权限用户 `HFishLite` 运行（root 仅用于安装/卸载等系统集成步骤，服务进程不以 UID 0 启动）。适用于自有网络或已获书面授权场景的防护与安全测试。

## 应用信息

| 项目 | 值 |
| --- | --- |
| 应用标识 `appname` | `HFishLite` |
| 当前版本 | 1.1.7 |
| 架构 | `all`（安装时按 `uname -m` 取官方 `linux-amd64` 或 `linux-arm64` 安装包） |
| 服务端口 | 4433（Web 管理台，HTTPS）；4434（节点通信，由 HFish 自身监听，`manifest` 不声明） |
| 运行身份 | `run-as=root`（仅安装/卸载系统集成等特权步骤，与包内 `config/privilege` 一致）；管理台与业务进程以应用专属低权限用户 `HFishLite` 运行，启动前回收 root 残留并拒绝以 UID 0 启动 |
| 数据目录 | `/var/apps/HFishLite/var/hfish`，软链接到 `/usr/share/hfish` |
| 最低系统版本 | `0.0.1` |
| 桌面入口 | HTTPS 直连 `https://<NAS 地址>:4433/web/`（不接入飞牛统一网关） |
| 安装包 | `HFishLite1.1.7.fpk`，136,319 字节 |

## 安装后

1. 从飞牛桌面打开「HFish 蜜罐」，或在浏览器访问 `https://<NAS 地址>:4433/web/`（自签证书需在浏览器确认例外）。
2. 默认账号 `admin`，默认密码 `HFish2021`，首次登录后请立即修改。
3. 节点通信使用 4434 端口。`manifest` 仅声明管理台 4433，4434 由 HFish 自身监听，若需从外部访问请在系统防火墙中放行。
4. 安装阶段默认联网下载官方安装包；也可在安装向导「安装包来源」填本地包绝对路径（须先用「文件管理」把官方包上传到 NAS，再粘贴路径，架构需匹配）。下载或本地包失败时按原因分类（域名解析、证书校验、HTTP 状态、超时、体积、目录结构、ELF 架构等）写入 `/var/apps/HFishLite/var/install-debug.log`，并自动回退备用下载源与 `wget` 通道。

## 运行设置（应用设置 → 运行设置 → 网络监听）

页面只有一个步骤「网络监听」，共 3 个可填写项与 3 条说明，文案只保留功能说明与填写要求（约 200 字）。

| 字段 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `wizard_enable_ipv6` | `switch` | `false` | 开启后管理台在 IPv4 与 IPv6 上均可访问；关闭时只监听 IPv4 |
| `wizard_bind_addr` | `select` | `auto` | 管理台监听地址，见下方选项表 |
| `wizard_bind_custom` | `text` | 空 | 仅当上一项选「手动填写网卡地址...」时生效，只接受 IPv4（四段 0–255），不得带端口；留空按「自动」处理 |

「监听地址」下拉选项：

| 选项文案 | 值 | 行为 |
| --- | --- | --- |
| 自动（全部网卡） | `auto` | 管理台写 `web_addr = ":4433"`，监听全部网卡 |
| 本机各网卡 IPv4（带网卡名） | 具体 IPv4 | 安装、升级、保存设置与每次启动时按当前网卡动态注入候选，选定后写 `web_addr = "<IP>:4433"` |
| 手动填写网卡地址... | `custom` | 走 `wizard_bind_custom` 手填 IPv4，用于候选未覆盖的场景；需要仅本机访问时在此手填 `127.0.0.1`（后端校验照常接受） |

补充行为：

- 节点通信地址 `api_addr` 恒为 `":4434"`。HFish 3.3.6 用 `"https://127.0.0.1" + api_addr` 拼接内置节点上报地址，`api_addr` 带 host 会导致内置节点永久离线，故不随监听地址变化。
- 候选注入由 `hfish_inject_bind_options` 用 `python3` / `python` 原子写入 `wizard/config`；解释器缺失或结构不符时只记 `warn` 日志并保留静态候选 + 手动填写，不阻断安装与启动。
- **启动自愈**：所选网卡地址在启动时已不在本机（网卡下线、DHCP 换址）时，自动回退为「自动（全部网卡）」并写 `bind heal` 日志，落回退标记防止平台重复注入旧地址，避免管理台不可达。保存设置时清除回退标记并刷新候选。

## 低端口蜜罐与「蜜罐部分离线」

服务进程以非 root 用户运行，无法绑定 1024 以下端口。HFish 自带的 `Tomcat(80)`、`TCP(135)` 蜜罐保持启用但不会监听成功，控制台会显示「蜜罐部分离线」，**属预期现象**：请关闭这两个蜜罐或改用高位端口。应用不申请任何文件能力（不使用 `setcap`），不通过提权方式绑定低端口。

## 版本历史

### 1.1.7（2026-12-29）

安装向导「网络监听」按真机反馈校正展示形态：

- **恢复「监听地址」字段**：样式与「应用设置 → 网络监听」一致（下拉），但 `options` 只有唯一一项「自动（全部网卡）」、`initValue=auto`，安装阶段不存在其它可选值，等同于固定自动且不可更改。
- **IPv6 开关与文字同行**：沿用平台 `switch` 默认渲染（文字在左、胶囊开关在右、同一水平行）；向导 JSON 无布局字段，左右顺序由客户端渲染决定，应用侧无法改为开关在左。
- **提示文案重构**：开关下方说明 IPv6 开启/关闭的可访问范围与防火墙前置条件；下拉下方说明安装阶段固定「自动（全部网卡）」的平台原因（安装向导不支持列出本机网卡），并给出装后在「应用设置 → 网络监听」选网卡或手填 IPv4 的替代路径。
- **后端未改**：安装脚本入口继续兜底 `wizard_bind_addr=auto`；`wizard/config` 完整下拉、网卡候选注入与启动自愈逻辑保持不变。
- 新增 `HFishLite1.1.7.fpk`（136,319 字节），1.1.6 归档为 `HFishLite_1.1.6_prev.fpk`。

### 1.1.6（2026-12-29）

安装阶段监听地址固定为「自动（全部网卡）」，安装向导不再询问监听地址：

- `wizard/install` 的「网络监听」步骤删除 `wizard_bind_addr`（下拉）与 `wizard_bind_custom`（手填 IPv4），只保留 `wizard_enable_ipv6` 开关；平台向导无 `disabled` / `readonly` / 条件显示能力，故以「不提供该字段」实现固定值。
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
- 安装向导新增「网络监听」步骤（`wizard_enable_ipv6` / `wizard_bind_addr` / `wizard_bind_custom`），安装回调新增 `hfish_apply_wizard_network` 把选择写入初始 `config.toml` 并持久化监听策略，安装后仍可在「应用设置 → 网络监听」修改。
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
- 后端联动：`hfish_validate_bind` 支持 `auto` / 具体 IPv4，拒绝 IPv6 与带端口写法；`hfish_web_listen_addr` 在选定网卡时写 `"<IP>:4433"`、自动时写 `":4433"`；`api_addr` 恒为 `":4434"`；`preflight` 与 `hfish_set_toml_addr` 按 `web_addr` / `api_addr` 分别校验；`hfish_expect_families` 在绑定具体网卡时只要求 IPv4 就绪。
- 启动自愈：所选网卡地址已不在本机时自动回退「自动（全部网卡）」并写 `bind heal` 日志、落回退标记；保存设置时清除标记并刷新候选。

本仓库自 1.0.9 起收录该应用，1.0.8 及更早版本未在仓库中提供安装包。

## 测试状态（1.1.7）

| 验证项 | 结果 |
| --- | --- |
| 生命周期脚本语法检查（13 个脚本，`bash -n`） | 13 项通过，失败 0 |
| 包内 `META-INF/checksums.json` 逐文件校验 | 20 个条目全部一致，失败 0 |
| 打包前自检 `tools/check_wizard.py` | 6 项通过，0 项警告，0 项失败 |
| 设备端自检脚本 `scripts/hfish_net_check.sh` | 已随包提供，`bash -n` 通过；设备上按 `PASS` / `WARN` / `FAIL` 输出 |
| `manifest` 与包体一致性 | `checksum` = `app.tgz` MD5，均 `4de470c73bbdf367cb64910a8ec32c41` |
| 签名完整性 | `META-INF` 3 个文件（`checksums.json`、`developer.crt`、`signature.json`），`RSA-SHA256`，签名 256 字节 |

## 安装包

| 文件 | 大小 | SHA256 |
| --- | --- | --- |
| `HFishLite1.1.7.fpk`（当前版本） | 136,319 字节 | `f4b373daf8484b8e8bf672a5a3263e77b458d11bdc77584366dfcd3ba58d3451` |
| `HFishLite1.1.6.fpk` | 136,379 字节 | `d30023b117b0f12097270457ba27f70578ba927c3672561deeb511924a338c83` |
| `HFishLite1.1.5.fpk` | 135,925 字节 | `3d908b9d6dbaebaf00d34758ee99feb707364c8b7ef49c590d3f8fad2a242c59` |
| `HFishLite1.1.2.fpk` | 134,132 字节 | `811f308579bf3d2208a83ce12e9b3f08e72b310977a22ec545cf135a5e7035d2` |
| `HFishLite1.1.0.fpk` | 133,327 字节 | `9b887918733bc9c656f1deabe3c490d3ffaff58e8c8495c0584ba230b1088b05` |
| `HFishLite1.0.9.fpk` | 137,538 字节 | `5e1c57da6276acb4f6acf4af46b17cbfa78bf12fd4f5584979f200fd03132275` |

包体小于 100 MB，安装包随仓库发布，`fnpack.json` 中 `download_url` 使用仓库相对路径 `HFishLite/HFishLite1.1.7.fpk`；同一份包同时作为 `v1.1.7` GitHub Release 资产提供下载。

下载后可核对（Linux / macOS）：

```bash
echo "f4b373daf8484b8e8bf672a5a3263e77b458d11bdc77584366dfcd3ba58d3451  HFishLite1.1.7.fpk" | sha256sum -c -
```

## 校验

- 使用上传证书 `developer.crt`（`CN=fnOS Development: dev_aecd7fd6fb (2135577404), OU=P1, O=fnOS`，签发者 `fnOS App Center CA`）签名，`META-INF/signature.json` 算法 `RSA-SHA256`，证书 SHA256 `7634a2937b7b460162d9cc03919f8e5cb357e1b4b4c391ee6c70df3aa4e4a70e`（与 `HFish` 应用同一开发者证书）。
- `manifest` 的 `checksum` 与包内 `app.tgz` 的 MD5 一致。
- 包内 `app.tgz` 顶层为 `config`、`scripts`、`ui`，不含统一网关文件。
- `manifest` 关键字段：`appname=HFishLite`、`version=1.1.7`、`service_port=4433`、`os_min_version=0.0.1`、`platform=all`、`checkport=true`、`ctl_stop=true`、`disable_authorization_path=true`。

## 源码

FPK 构建源码位于 [`src/`](src/)，目录布局与官方 `fnpack` 标准一致：`manifest`、`ICON.PNG`、`ICON_256.PNG`、`cmd/`、`config/`、`wizard/` 在包根，运行文件归入 `app/`（`app/scripts`、`app/ui`）。

`tools/` 为不随包发布的打包前工具：`tools/check_wizard.py` 校验四个向导文件的结构、字段类型、`tips` 非空与 `manifest` 版本号一致性，构建前执行 `python tools/check_wizard.py`，输出 `PASS` / `WARN` / `FAIL`。设备侧网络自检脚本 `app/scripts/hfish_net_check.sh` 随包发布，部署后可直接在 NAS 上执行排障。构建与调试说明见 [`src/README.md`](src/README.md)。

## 构建

```text
fnpack build          # 输出 HFishLite.fpk，随后按版本号重命名为 HFishLite1.1.7.fpk
```

打包成功后不得再修改包内文件；应用内容变化必须递增版本并重新构建。

## 免责与授权

HFish 为微步在线（ThreatBook）出品的蜜罐产品，本包是在飞牛 fnOS 上的独立封装版本，与微步在线无隶属或背书关系。安装时获取的 HFish 程序版权归微步在线所有。请仅用于自有网络或已获书面授权的防护与安全测试，严禁用于任何非法用途；分发与使用前请自行确认符合 HFish 官方许可条款与当地法律法规。
