---
AIGC:
    Label: "1"
    ContentProducer: 001191440300708461136T1XGW3
    ProduceID: 5230dcbe445f5807a81f594b0672b1f0_f1a8c6dc025911f2b8f452540038ca45
    ReservedCode1: 3USW/2AR4T6PYbqZJV3R8VSO9Zref6WOL9HwH51ut+DYeyR+9qbAnwkt7vBZjbrHGsSGFHM5F5Wuvg1MfwGP9mKYsQh9LxufeGM0e/t6iyQlWbpgwX/58LoyLfiCa1ix67/SUD/TPWD2Up1vLCq9217P2B0s3mRnMHRwsmaKmw7lJq6RXnHRfXUKLBY=
    ContentPropagator: 001191440300708461136T1XGW3
    PropagateID: 5230dcbe445f5807a81f594b0672b1f0_f1a8c6dc025911f2b8f452540038ca45
    ReservedCode2: 3USW/2AR4T6PYbqZJV3R8VSO9Zref6WOL9HwH51ut+DYeyR+9qbAnwkt7vBZjbrHGsSGFHM5F5Wuvg1MfwGP9mKYsQh9LxufeGM0e/t6iyQlWbpgwX/58LoyLfiCa1ix67/SUD/TPWD2Up1vLCq9217P2B0s3mRnMHRwsmaKmw7lJq6RXnHRfXUKLBY=
---







# HFish Lite —— 飞牛 fnOS（FPK）第三方应用工程

本工程用于把 HFish 蜜罐管理端封装为飞牛 fnOS 第三方应用（FPK），不内置 HFish 程序文件，而是在安装阶段按设备 CPU 架构获取官方安装包并执行官方安装命令。

- 工程根目录：`C:\Users\54564\fpkbuild\hfish-lite`
- 应用标识：`HFishLite`（`appname`），显示名：`HFish 蜜罐（轻量版）`
- 版本：`1.1.7`（1.1.7 变更见 0.13 节：安装向导「网络监听」恢复「监听地址」下拉但只保留唯一选项「自动（全部网卡）」、IPv6 开关与文字同行、提示文案重构，装后仍可在「应用设置 → 网络监听」选网卡或手填 IPv4；1.1.6 变更见 0.12 节：安装阶段监听地址固定为「自动（全部网卡）」、安装向导「网络监听」步骤不再提供监听地址修改项（平台无 disabled/readonly/条件显示能力），装完仍可在「应用设置 → 网络监听」选网卡或手填 IPv4；1.1.5 变更见 0.11 节：删除三处冗余描述、提示按控件就近精简、新增网络监听自检与打包前自检脚本、开关保持平台默认渲染；1.1.1 内容：①「安装包来源」精简全部字段说明并删除 `wizard_sha256` 字段，安装包完整性改由体积、可解压、目录结构与官方 HTTPS 通道校验，`hfish_install.sh` 的 `verify_sha256` 与调用、两份 `common.sh` 的诊断日志同步去掉该字段，删除后不报错、不阻断安装；②`wizard_package_path` 支持粘贴 NAS / 手机 / 电脑上传后的文件绝对路径，自动容错首尾空格、外层引号与 `file://` 前缀，填成目录时按版本与架构自动取名，路径无效或文件缺失回退联网下载（官方字段规范无文件浏览控件，tips 已写明先上传再粘贴路径）；③安装向导新增「网络监听」步骤（`wizard_enable_ipv6` / `wizard_bind_addr` / `wizard_bind_custom`），安装回调新增 `hfish_apply_wizard_network` 把选择写入初始 `config.toml` 并持久化监听策略，安装后仍可在「应用设置 → 网络监听」修改；④`wizard_bind_custom` 仅在 `wizard_bind_addr=custom` 时生效，其余取值在 `hfish_opt_bind` 中被明确忽略并记日志，`config_callback` 的报错文案同步移除已删除的 `127.0.0.1` 静态候选提法（官方规范既无文件浏览控件也无条件显示属性，依据与替代实现见第 8 章）；⑤升级向导同步精简说明并删除 `wizard_sha256`；历史：`1.1.0`（按「满 9 进 1」规范化版本号：每段只允许一位数字，`1.0.9` 之后为 `1.1.0`，不再使用 `1.0.10`/`1.0.11` 这类两位段位；内容与 `1.0.11` 完全一致——删除「监听地址」下拉的 `127.0.0.1（仅本机访问）` 候选、精简 `desc` 与更新说明、向导各字段补 `tips`、安装须知精简到 300 字以内，详见 0.10 节；`1.0.11`（精简说明文案：同上四项改动，安装须知由 863 字压到 300 字以内，删除实现层描述）；`1.0.10`（精简下拉选项、应用介绍与向导引导：①「应用设置 → 运行设置」的「监听地址」下拉删除「127.0.0.1（仅本机访问）」候选，现为「自动（全部网卡）」+ 本机各网卡 IPv4（安装/升级/保存/启动时注入）+「手动填写网卡地址…」，`wizard/config` 静态选项与两份 `common.sh` 的 `hfish_write_bind_options` 注入脚本同步移除该项，涉及静态候选的日志/注释改为「自动 / 手动填写」，`hfish_validate_bind` 等后端校验逻辑不变（手动填写仍接受合法 IPv4，含 `127.0.0.1`）；②精简 `manifest`：`desc` 压缩到 300 字以内（只讲用途、按架构联网获取官方包、低权限运行、管理台默认监听全部网卡可在应用设置选网卡、端口 4433/4434、低端口蜜罐预期、卸载保留数据），`changelog` 只保留 1.0.10 一条并删除全部历史条目；③安装与升级向导每个参数字段补齐 `tips` 引导（用途、默认值含义、留空/填错后果，见第 8 章）；`1.0.9`（精简「运行设置」页面文案并把监听地址改为网卡下拉：①页面只保留功能说明与填写要求，管理台端口说明与低端口蜜罐说明合并为一条，文案由约 640 字压缩到约 200 字；②监听地址由输入框改为 `select`，默认「自动（全部网卡）」，另含「仅本机 127.0.0.1」、本机各网卡 IPv4（带网卡名）与「手动填写网卡地址…」兜底项，候选在安装/升级/保存/启动时注入刷新，注入失败退回静态候选 + 手动填写、不阻断流程；③后端联动：`web_addr` 按选择写 `"<IP>:4433"` 或 `":4433"`，`api_addr` 恒 `":4434"`，落盘校验与 `preflight` 按 key 分别校验，绑定具体网卡时只要求 IPv4 就绪；④启动时若所选网卡地址已不在本机，自动回退「自动」并记录 `bind heal` 日志（见 4.2）；`1.0.8`（修复内置节点长期离线 + 低端口蜜罐口径更正：①监听地址统一写 host 留空的 `":4433"`/`":4434"`（IPv6 关闭分支也不再写 `0.0.0.0:端口`，见 4.2），`preflight` 增加 host 段必须为空的硬校验；②新增内置节点上报地址自愈 `hfish_heal_node_server_addr`，安装/升级/启动三条路径自动把 `clients.server_addr` 从 `https://127.0.10.0.0.0:4434` 纠正为 `https://127.0.0.1:4434`，多级兜底并留日志（见 4.2.1）；③`Tomcat(80)`、`TCP(135)` 蜜罐保持启用不改功能，明确「非 root 无法绑定 1024 以下端口，控制台显示『蜜罐部分离线』属预期」（见 4.3）；`1.0.7`（精简「应用设置 → 运行设置 → 网络监听」页面的选项文案：删除「启用 IPv6 监听」后的「（默认关闭；开启后 IPv4 与 IPv6 均可访问，建议仅在受控内网开启）」与「监听地址」后的「（可选，留空或 0.0.0.0 表示全部网卡；可填单个 IPv4 地址限定网卡）」两段括号提示，选项主标题保留为「启用 IPv6 监听」「监听地址」；开关与输入框的字段名、默认值、校验规则、页面提示说明与功能逻辑均未改动，IPv6 双栈行为与监听地址校验与 1.0.6 一致；`1.0.6`（修复开启 IPv6 监听后应用无法启用：1.0.5 及以前开启 IPv6 时把 `config.toml` 写成 `web_addr = ":::4433"`/`api_addr = ":::4434"`——IPv6 通配 `::` 与端口直接相连、缺中括号，Go `net.Listen` 以 `too many colons in address` 直接拒绝，HFish 不监听端口，平台 120 秒健康检查超时后回滚；1.0.6 改为 Go 双栈合法写法（host 留空的 `":4433"`/`":4434"`，与官方 `config.init.toml` 一致），关闭 IPv6 时仍写 `0.0.0.0`，并新增监听地址严格校验、启动前 `preflight` 地址校验与 IPv4/IPv6 协议族双重就绪判定、失败时把实际地址与 `bindv6only`/`config.toml`/主程序日志尾部写入 `install-debug.log`；`1.0.5`（修复应用启用（`init`）阶段启动失败并回滚：设备实测主程序每 5 秒输出 `[WARN] service.go:99: not found version dir[/vol1/@appdata/HFishLite/hfish/3.3.7]`，而实际部署目录是 `hfish/3.3.6`，4433 始终未监听后被平台超时回滚；1.0.5 改为按实际部署动态解析版本目录、启动前对齐版本状态并同步顶层启动二进制、隔离 `/usr/share/hfish` 实体残留、失败时把主程序日志尾部与关键判断写入 `install-debug.log`；`1.0.4`（修复安装阶段 `installer.acquire_package` 退出码 1 无法定位原因：把获取官方安装包的每个失败分支细化为可区分的原因分类，补齐 curl/wget 退出码、HTTP 状态码、解析地址、已下载字节、剩余空间与耗时等诊断字段，增加「curl 失败回退 wget、主源失败回退备用源」双通道回退并让离线包 `wizard_package_path` 参与兜底；`1.0.3` 修复安装前检查阶段报"应用包内缺少 scripts/common.sh，无法执行安装前检查"，统一 8 个生命周期脚本的公共脚本定位逻辑并随包附带 `cmd/_shared/common.sh`；`1.0.2` 修复安装阶段被 HFish 官方 `install.sh` 误杀导致"执行脚本出错且原因未知"，并把 manifest 收敛到低版本系统可安装；`1.0.1` 为按审核意见整改的版本；`1.0.0` 为提交审核的初版）
- 支持架构：`x86_64`（→ 官方 `linux-amd64` 包）、`aarch64`（→ 官方 `linux-arm64` 包）
- 构建产物：`D:\FnDepotWork\HFishLite\HFishLite1.1.7.fpk`（`fnpack build` 固定输出同名 `HFishLite.fpk`，构建后按版本号重命名，避免同名覆盖；上一版按归档规则保留为 `HFishLite_1.1.6_prev.fpk`，更早的 `HFishLite_1.1.5_prev.fpk` 一并保留）

## 0.0 安装包命名规范（文件名携带版本号）

| 事项 | 做法 | 位置 |
| --- | --- | --- |
| 产物同名覆盖、新旧包易混淆 | `fnpack build` 输出固定为 `HFishLite.fpk`（工具行为不可改），构建成功后立即重命名为 `HFishLite<版本>.fpk`，当前版本产物为 `HFishLite1.1.7.fpk`；目录中不再保留同版本号的第二份包 | 构建流程、第 13 节 |
| 应用中心识别版本 | 依赖 `manifest` 的 `version` 字段（当前 `1.1.7`）与 `changelog`，不改动业务内容即可区分包；升级/重装以 manifest 版本为准 | `manifest` |
| 回滚包 | 仅保留不同版本的旧包（`HFishLite_1.0.0_prev.fpk`、`HFishLite_1.0.1_prev.fpk`、`HFishLite_1.0.2_prev.fpk`、`HFishLite_1.0.3_prev.fpk`、`HFishLite_1.0.4_prev.fpk`、`HFishLite_1.0.5_prev.fpk`、`HFishLite_1.0.6_prev.fpk`、`HFishLite_1.0.7_prev.fpk`、`HFishLite_1.0.8_prev.fpk`、`HFishLite_1.0.9_prev.fpk`），同版本历史构建不作为回滚包留存 | 工程根目录 |
| 版本号取值依据 | 飞牛官方 Manifest 文档只给出三段式示例（`1.0.0`、`2.1.3-beta`），**未声明支持四段**（`1.0.3.1` 之类），故保持三段式 `1.0.6`，不引入文档未支持的格式 | 第 3.2 节 |

**功能说明**：本次 1.0.7 只改动 `wizard/config` 中两个选项的 `label` 文案——删除「启用 IPv6 监听」后的括号提示与「监听地址」后的括号说明，保留纯标题；两个 item 的 `field` / `type` / `initValue` / `rules`、页面两条 `tips` 说明、`cmd/config_callback` / `app/scripts/common.sh` / `cmd/main` 的监听逻辑全部未改动，IPv6 双栈写法与监听地址校验行为与 1.0.6 完全一致；同步 `manifest` 的 `version` 与 `changelog`、本 `README.md`。

**1.0.6 功能说明（历史）**：本次 1.0.6 改动集中在「IPv6 开启后的监听地址写法」与「启动前的监听协议族校验」，涉及 `app/scripts/common.sh` 的 `hfish_validate_bind` / `hfish_opt_bind` / `hfish_listen_addr` / `hfish_validate_listen_addr` / `hfish_set_toml_addr` / `hfish_apply_listen_config` / `hfish_expect_families` / `hfish_bindv6only` / `hfish_ipv6_support` / `hfish_read_toml_addr` / `hfish_listen_snapshot` / `hfish_port_connect` / `hfish_listen_families` / `hfish_dump_listen_diag`，`cmd/main` 的 `preflight` / `wait_ready` / `start_app` 失败分支，`cmd/config_callback` 的地址校验与持久化，以及 `wizard/config` 的 IPv6 文案与前端规则。

**1.0.5 功能说明（历史）**：本次 1.0.5 改动集中在「启动/启用链路」与「版本状态一致性」，涉及 `cmd/main` 的 `verify_manager_binary` / `current_version` / `start_app` / 启动失败诊断，`app/scripts/common.sh` 新增的 `hfish_version_dirs` / `hfish_max_version_dir` / `hfish_dir_has_version` / `hfish_read_version_mark` / `hfish_read_config_version` / `hfish_align_version_state` / `hfish_align_version_mark` / `hfish_align_config_version` / `hfish_quarantine_orphan_packages` / `hfish_clean_stale_locks` / `hfish_quarantine_file` / `hfish_sync_top_binary` / `hfish_quarantine_system_residue` / `hfish_runlog_missing_version` / `hfish_dump_proc_logs` / `hfish_version_state_dump`，以及 `app/scripts/hfish_install.sh`（安装期隔离系统残留、部署后与官方 `install.sh` 后二次对齐版本状态并重建软链、收尾同步顶层二进制）与 `app/scripts/hfish_uninstall.sh`（卸载期隔离系统残留、保留数据时对齐版本状态），并同步 `cmd/_shared/common.sh`、`manifest` 的 `version` 与 `changelog`、本 `README.md`。1.0.4 的「获取官方安装包」改造（下载双通道/多源回退/原因分类）原样保留，未改动。

**1.0.4 功能说明（历史）**：本次 1.0.4 只改动「获取官方安装包」这一段实现（`app/scripts/hfish_install.sh` 的 `acquire_package` / `hfish_download_engine` / `hfish_download_url` / `resolve_local_package` / `verify_package`，以及 `app/scripts/common.sh` 新增的 `hfish_curl_rc_reason` / `hfish_wget_rc_reason` / `hfish_download_bases` / `hfish_dns_probe` / `hfish_disk_free_mb` / `hfish_url_host`），并同步 `cmd/_shared/common.sh`、`manifest` 的 `version` 与 `changelog`、本 `README.md`。安装前检查定位逻辑（1.0.3 修复）、中性路径自保护（1.0.2 修复）、官方 `install.sh` 执行与副作用回收、启动/停止/卸载/向导/配置/图标全部与 1.0.3 一致，未做改动。

## 0.16 1.2.2 变更要点（仅递增版本号并重建，用于区分 1.2.1 构建产物）

- 与 1.2.1 功能、向导结构、脚本逻辑完全一致（脚本文件逐字节相同）；`manifest.version` 递增为 `1.2.2`，安装包重新构建并重新签名。
- 构建前把源码文本文件换行统一为 LF：仓库缺少 `.gitattributes`，`core.autocrlf=true` 的机器执行 `git restore` / `checkout` 后 `cmd/*`、`wizard/*`、`app/scripts/*.sh` 等 23 个文本文件会被写成 CRLF，打出的包在 fnOS 上会因 `bad interpreter` 无法执行。本版新增 `.gitattributes`（`* text=auto eol=lf`）固定换行。
- 打包前自检的版本一致性要求随之变为 `version=1.2.2`。

## 0.15 1.2.1 变更要点（仅递增版本号，用于区分早期同号旧包）

- 1.2.0 与 1.2.1 功能、向导结构、脚本逻辑完全一致；1.2.1 仅把 `manifest.version` 递增，原因是早期 1.2.0 包（136,553 字节）的安装须知「安装要点」仍保留第 ③ 条按自动方式监听的固定说明，而同号不同包在应用中心无法区分。
- 定稿 1.2.0（136,657 字节）与 1.2.1（136,740 字节）的 `wizard/install`、`wizard/config` 中地址配置类表述均为 0 次；早期 1.2.0 包因此不可作为交付物，已归档为 `HFishLite1.2.0_prev.fpk`。
- 打包前自检的版本一致性要求随之变为 `version=1.2.1`。

## 0.14 1.2.0 变更要点（IPv6 勾选框与标签同行 + 汉字取值 + 只读态单状态）

- **呈现形态**：应用设置「运行设置」与安装向导「网络监听」的 IPv6 字段统一为勾选框，且勾选框与其标签「启用 IPv6 监听」处于同一行，不再出现「标签独占一行、控件另起一行」的两行形态。
- **取值汉字化**：`initValue="关闭"`，`options=[{"label":"开启","value":"开启"}]`，安装向导与应用设置的选项文案统一为「开启」；只读态不再出现 `false` / `开启 IPv6` 这类英文值与长文案混排。
- **只读态单一状态**：应用设置只读态只呈现当前状态一个标签——勾选为「开启」、未勾选为「关闭」，不再同时列出两个状态标签。该形态依赖平台只读态渲染，最终以真机为准。
- **脚本真值**：`app/scripts/common.sh` 与 `cmd/_shared/common.sh` 的 `hfish_wizard_flag_true` 真值集合增加 `开启|启用|是`；`hfish_opt_ipv6` 仍以 `${wizard_enable_ipv6+x}` 判断字段是否提交，未勾选（关闭）只监听 IPv4，卸载确认的删除勾选框沿用同一判据。
- **文案重写**：向导 `tips` 按最新行为重述——勾选/不勾选的实际监听范围、4433 固定由本应用声明并检测、4434 由 HFish 自身监听需自行放行、低端口蜜罐「部分离线」属预期且主程序无 `setcap`。`manifest.desc`（应用介绍）与安装向导「安装须知」已不再出现「监听地址」相关表述，安装向导全文该词出现 0 次；`wizard/config`（应用设置）也不再出现相关说明，整个包内该词只保留在脚本与文档的历史说明中。
- **未改动**：`wizard` 字段集、`manifest` 端口与权限字段、生命周期脚本逻辑、`hfish_inject_bind_options`（1.1.9 起不再参与展示，保留兜底）均未变。

## 0.13 1.1.7 变更要点（安装向导「监听地址」单选项 + IPv6 开关同行）

> 注：本节的 switch 形态与「监听地址」字段均已被后续版本取代——1.1.8 起 IPv6 改回 checkbox，1.1.9 起监听地址字段整体移除，1.2.0 起取值为汉字「关闭 / 开启」，以 0.14 节为准。下文仅作历史记录。



1. **需求**：①「启用 IPv6 监听」的开关与文字放在同一行；②「监听地址」样式与「应用设置 → 网络监听」一致，但固定为「自动（全部网卡）」，没有下拉其它选项。

2. **向导改动**（`wizard/install` 第 3 步「网络监听」，顺序如下）：
   - `switch wizard_enable_ipv6`，label「启用 IPv6 监听」，`initValue="false"`——平台默认渲染即文字在左、胶囊开关在右、同一水平行；向导 JSON 无 `layout` / `order` / `align` / `controlPosition` 属性，左右位置由客户端写死，应用侧无法把开关挪到文字左侧或前方（改用 `checkbox` 会变成勾选框样式，故不改）。
   - `tips`：说明 IPv6 开启后可访问范围（IPv4 与 IPv6 均可访问）、关闭时只监听 IPv4，以及开启前需确认上游防火墙与访问控制策略。
   - `select wizard_bind_addr`，label「监听地址」，`initValue="auto"`，`options` 仅 `{"label": "自动（全部网卡）", "value": "auto"}`——与运行配置同款下拉外观，但只有一个候选，安装阶段无法改成指定网卡。
   - `tips`：说明安装阶段固定「自动（全部网卡）」的原因是安装向导不支持列出本机网卡；需要单网卡监听请装后在「应用设置 → 网络监听」从本机网卡地址中选择，或手动填写该网卡 IPv4。

3. **安装侧未改**（`app/scripts/hfish_install.sh` 的 `main`）：入口继续显式置 `wizard_bind_addr="auto"`、`wizard_bind_custom=""` 并记日志；`hfish_opt_bind` 取值顺序仍为 `wizard_bind_addr` → 状态记录 `bind_addr` → `HFISH_DEFAULT_BIND`。

4. **装后能力未改**：`wizard/config` 的完整下拉、`hfish_inject_bind_options` 网卡候选注入（安装/升级/保存/启动四时点）、手填 IPv4 校验与绑定具体网卡的回退自愈逻辑均保持原样。

5. **文案同步**：`manifest.desc` 与 `changelog` 改为「安装向导中仅展示唯一选项『自动（全部网卡）』、安装阶段不可更改，装后可在应用设置修改」；`app/scripts/common.sh` 中 1.1.6 起「安装向导不再收集该字段」的注释同步为 1.1.7 起「以单选项形式呈现」。

6. **出包**：`fnpack build -d .\src` 后把 `HFishLite.fpk` 重命名为 `HFishLite1.1.7.fpk`（136,319 字节）；1.1.6 归档为 `HFishLite_1.1.6_prev.fpk`，1.1.5 回滚包 `HFishLite_1.1.5_prev.fpk` 一并保留，均不删除、不覆盖。

## 0.12 1.1.6 变更要点（安装时监听地址固定为「自动（全部网卡）」）

1. **需求**：安装向导里的监听地址不提供选择，安装时一律按「自动（全部网卡）」；安装完成后仍可在应用设置里改。

2. **向导改动**（`wizard/install`）：
   - 「网络监听」步骤删除 `wizard_bind_addr`（下拉）与 `wizard_bind_custom`（手动 IPv4 输入）两个字段，该步骤只剩 `wizard_enable_ipv6` 开关；
   - 原「监听地址」与「手动填写」两条提示合并为一条只读提示：安装时固定「自动（全部网卡）」、安装向导不提供修改，原因是安装向导不支持列出本机网卡；需要单网卡监听请装后在「应用设置 → 网络监听」选择或手动填写 IPv4；
   - 安装须知「安装要点」第③条同步改为「安装时固定自动、装后可改」。
   - 未使用 `disabled` / `readonly` / 条件显隐：平台向导规范只支持 `text` / `password` / `radio` / `checkbox` / `select` / `switch` / `tips`，`rules` 仅 `required` / `min` / `max` / `len` / `pattern`，没有任何置灰或条件显示能力（见 8.1），因此以「不提供该字段」实现固定值。

3. **安装侧兜底**（`app/scripts/hfish_install.sh` 的 `main`）：入口显式置 `wizard_bind_addr="auto"`、`wizard_bind_custom=""` 并记日志，防止平台残留旧向导变量影响；`hfish_opt_bind` 的顺序仍是 `wizard_bind_addr` → 状态记录 `bind_addr` → `HFISH_DEFAULT_BIND`，故安装阶段天然落在自动。`wizard/config` 的监听地址下拉、`hfish_inject_bind_options` 网卡候选注入、手动填写校验全部保留不变，装的只是「安装向导不再问」。

4. **文案同步**：`manifest.desc` 由「安装向导可设置 IPv6 与监听地址」改为「安装向导可设置 IPv6，监听地址安装时固定为『自动（全部网卡）』且向导中不提供修改，装后可在应用设置选网卡或手填 IPv4」；`app/scripts/common.sh` 中 1.1.6 相关注释同步说明安装向导不再收集这两个变量。

## 0.11 1.1.5 变更要点（删除冗余文案 + 网络监听自检脚本 + 打包前自检）

1. 应用介绍（`desc`）删掉三处与实现不符的描述：「不内置 HFish 程序文件」「也可填本地安装包绝对路径离线安装」「卸载保留数据与配置」，改按实际行为表述（按 CPU 架构从官方地址下载并执行官方安装命令；卸载时数据是否保留由卸载开关决定）。
2. 卸载确认页提示拆短，只说明卸载执行了什么动作，不再写「默认保留」，保留与删除由 `wizard_purge_data` 开关决定。
3. 网络监听步骤的提示按「控件—提示」一一对应精简：IPv6 开关、监听地址下拉、手动填写、端口策略各一条，不再重复。
4. 新增 `app/scripts/hfish_net_check.sh` 网络监听自检脚本（打包后位于 `/var/apps/HFishLite/target/scripts/`）：
   - 逐项检查 python 是否可用、网卡枚举、`wizard/config` 定位与可写性、下拉候选数量、注入标记、`config.toml` 的 `web_addr`/`api_addr`、4433/4434 监听状态；
   - 输出 PASS / WARN / FAIL，退出码 0 / 1 / 2，`--json` 输出机器可读结果，日志追加 `${TRIM_PKGVAR}/net-check.log`；
   - 用途：安装向导「监听地址」下拉里没有本机网卡时，用它定位断在「枚举 / 定位 / 写盘 / 注入时点」哪一环，不必翻整份安装日志。
5. 新增 `tools/check_wizard.py` 打包前自检（本地运行 `python tools\check_wizard.py`）：校验三个向导文件的结构、`type` 取值、`tips.helpText` 非空、`select` 选项完整性、字段不重复，以及 `manifest` 版本号与 `changelog` 首段是否一致。
6. 开关控件保持平台默认渲染：胶囊开关 + 文字在左、开关在右。平台 `switch` 不支持把控件置于文字之前，也没有任何布局字段（见 8.1），因此不采用 `checkbox` 替换，也未注入非官方字段。

## 0.10 1.1.0 变更要点（版本号规范化：满 9 进 1）

**需求**：内容与 `1.0.11` 完全一致，仅按「版本号满 9 进 1」把版本号由 `1.0.11` 修订为 `1.1.0`——manifest 每段只允许一位数字，不得出现 `1.0.10`/`1.0.11` 这类两位段位；重新出包 `HFishLite1.1.0.fpk` 并重出 1.1.0 效果图。

**版本号规则**：飞牛应用版本号按 `主.次.修订` 三段式，本工程约定**每段取值 `0`～`9`，满 9 进 1**。历史演进中曾出现 `1.0.10`、`1.0.11` 这类两位段位，本次统一回归一位段位：`1.0.9` →（修订位满 9 再进 1）→ `1.1.0`。后续若 `1.1.9` 之后继续迭代，下一次为 `1.2.0`，不再写 `1.1.10`。

**① manifest**：`version=1.1.0`；`changelog` 只保留 `1.1.0` 一条，内容沿用 `1.0.11` 那条（删 `127.0.0.1（仅本机访问）` 候选、精简 `desc` 与更新说明、向导各字段补引导、安装须知精简至 300 字以内），并补一句「版本号改为每段仅一位数字的规范形式（满 9 进 1）」，全文不出现 `1.0.10`/`1.0.11`。`desc` 与 `1.0.11` 一致（292 字，未改）。

**② 旧包归档**：`HFishLite1.0.10.fpk` 保留为 `HFishLite_1.0.10_prev.fpk`、`HFishLite1.0.11.fpk` 更名为 `HFishLite_1.0.11_prev.fpk`，均不删除、不覆盖。

**③ 代码与脚本零改动**：`cmd/`、`wizard/`、`config/`、`ui/`、`app.tgz` 内容与 `1.0.11` 完全一致（仅 `manifest` 的 `version`/`changelog` 变化），签名在改 manifest 后重签。

**④ 效果图**：三张 1.1.0 效果图（运行设置 / 应用介绍 / 安装向导）仅把界面内版本标注改为 `1.1.0`，布局、配色、文案与 `1.0.11` 一致。

**出包**：`fnpack build` 输出 `HFishLite.fpk` 后重命名为 `HFishLite1.1.1.fpk`；签名后不再改包体。

## 0.9 1.0.10 变更要点（删除 127.0.0.1 候选 + 精简 manifest + 向导参数引导）

**需求**：①删除「监听地址」下拉中的「127.0.0.1（仅本机访问）」选项；②精简应用介绍与更新说明（更新说明只保留最新版本）；③安装/升级向导所有参数补引导说明；④出包 `HFishLite1.0.10.fpk`。

**① 下拉删项**：`wizard/config` 的 `wizard_bind_addr.options` 现为「自动（全部网卡）」= `auto` + 「手动填写网卡地址...」= `custom`，运行期由 `hfish_write_bind_options` 在两者之间注入本机各网卡 `<IP>（<网卡名>）`；`app/scripts/common.sh` 与 `cmd/_shared/common.sh`（两份字节一致）删除了原先固定注入的 `{"label": "127.0.0.1（仅本机访问）", "value": "127.0.0.1"}` 项，`hfish_inject_bind_options` 的两条兜底日志与函数头注释由「自动 / 127.0.0.1 / 手动填写」「静态候选 + 手动填写」统一改为「自动 / 手动填写」。**后端校验未放宽也未收紧**：`hfish_validate_bind` / `hfish_validate_listen_addr` / `hfish_opt_bind` 行为与 1.0.9 一致，历史配置里已保存的 `127.0.0.1` 仍被接受并照常写 `web_addr = "127.0.0.1:4433"`；用户需要仅本机访问时，在「手动填写网卡地址」填 `127.0.0.1` 即可。

**② manifest 精简**：`version=1.0.10`；`desc` 由多条实现细节压缩到 300 字以内，只保留用途（轻量封装 HFish 管理端）、按 CPU 架构联网获取官方安装包、`HFishLite` 低权限运行、管理台 4433 / 节点通信 4434、默认监听全部网卡且可在应用设置里选网卡、低端口蜜罐显示「蜜罐部分离线」属预期、卸载保留数据与配置；`changelog` 删除 1.0.9 及更早的全部历史条目，只保留 1.0.10 一条，说明本次三项改动。

**③ 向导引导**：`wizard/install`（`wizard_hfish_version`、`wizard_download_base`、`wizard_package_path`，以及 1.1.1 新增的「网络监听」步骤 `wizard_enable_ipv6`/`wizard_bind_addr`/`wizard_bind_custom`）与 `wizard/upgrade`（`wizard_hfish_version`、`wizard_package_path`）每个字段后各留一条简短 `tips`，写明用途、默认值含义、留空/填错的后果（下载 404、`LOCAL_PATH_INVALID`、架构不匹配等），措辞与脚本实际行为对齐；1.1.1 起删除 `wizard_sha256` 及其 `SHA256_MISMATCH` 相关说明。

**出包**：`HFishLite1.0.9.fpk` 归档为 `HFishLite_1.0.9_prev.fpk`（不覆盖、不删除），新包 `HFishLite1.0.10.fpk`。

## 0.8 1.0.9 变更要点（精简「运行设置」文案 + 监听地址下拉）

**需求**：①精简应用「运行设置」页面描述，只保留功能说明与填写要求；②监听地址由输入框改为网卡下拉并增加「自动」选项；③页面可选值必须与后端保存、启动校验一致；④出包 `HFishLite1.0.9.fpk`。

**页面（`wizard/config`）**：步骤「网络监听」保留 4 类内容——`switch wizard_enable_ipv6`（启用 IPv6 监听，默认关）、`select wizard_bind_addr`（监听地址，默认「自动（全部网卡）」）、`text wizard_bind_custom`（手动填写网卡地址，兜底）、以及一条合并提示（管理台 4433 / 节点通信 4434 端口说明 + 低端口蜜罐说明）。页面文字由约 640 字压缩到约 200 字，删除 `config.toml` 写法、Go 双栈实现细节、`manifest` 元信息、`ss`/`curl` 验证命令等面向开发者的内容（这些仍保留在本 README 第 4 章与第 12 章）。

**下拉候选**：飞牛 `select` 只支持静态 `options`，没有页面加载时枚举网卡的接口，因此候选由后端按运行时报文注入——`hfish_write_bind_options` 用 `python3`/`python` 原子改写可写副本的 `wizard_bind_addr.options`，固定前两项「自动（全部网卡）」= `auto`、「127.0.0.1（仅本机访问）」= `127.0.0.1`（**该项已在 1.0.10 删除，见 0.9**），随后按 `hfish_iface_ipv4_map` 注入 `<ip>（<网卡名>）`，末项「手动填写网卡地址...」= `custom`；`hfish_inject_bind_options` 在安装（`install_callback`）、升级（`upgrade_callback`）、保存设置（`config_callback`）、每次启动（`cmd/main`）四个时点探测运行时可写 `wizard/config`（`$(dirname TRIM_APPDEST)/wizard/config`、`TRIM_APPDEST/wizard/config`、`/var/apps/<appname>/wizard/config`、`TRIM_PKGINST_TEMP_DIR/wizard/config` 等），成功写 `HFISH_BIND_OPTIONS_FILE` 标记。**兜底**：缺少解释器、副本不可写或结构不符时只写 `warn` 日志不阻断安装/启动，页面退回静态两项（自动 / 手动填写），手动项走 `wizard_bind_custom`（pattern 限定为合法 IPv4，拒绝带端口与非法段），保存时由后端二次校验。

**后端联动**：`hfish_validate_bind` 接受 `auto`/空/`0.0.0.0`/`::`/`[::]`（规范化为空 host）与具体 IPv4，拒绝 IPv6 字面量与带端口写法；`hfish_opt_bind` 在 `wizard_bind_addr=custom` 时改读 `wizard_bind_custom`，为空回退 `auto`；`hfish_web_listen_addr` 选定网卡时输出 `<IP>:4433`、自动时输出 `:4433`，`hfish_api_listen_addr` 恒为 `:4434`（`api_addr` 带 host 会让 HFish 拼出无法解析的内置节点上报地址，见 0.7）；`hfish_validate_listen_addr` 对 `api_addr` 只允许空 host、对 `web_addr` 额外允许本机存在的 IPv4；`preflight` 与 `hfish_set_toml_addr` 分别按 `web_addr` / `api_addr` 校验后才落盘；`hfish_expect_families` 在绑定具体网卡时只要求 IPv4，避免 wait_ready 误判。

**启动自愈**：`hfish_heal_bind_addr` 在启动写配置前检查所选网卡地址是否仍在本机，不在则清空 `wizard_bind_addr`/`wizard_bind_custom`、把状态 `bind_addr` 写回 `0.0.0.0`、落 `HFISH_BIND_FALLBACK_FILE` 标记（防止平台重复注入旧地址反复回退），并记录 `bind heal` 日志；保存设置成功时清除该标记，让用户新选择立即生效。

**出包**：`manifest` `version=1.0.9` 并追加本段 changelog；`HFishLite1.0.8.fpk` 归档为 `HFishLite_1.0.8_prev.fpk`（不覆盖、不删除），新包 `HFishLite1.0.9.fpk`。

## 0.7 1.0.8 修复要点（内置节点离线 + 低端口蜜罐口径）

**需求**：①修复内置节点离线；②修复「蜜罐部分离线」的说明口径但**保留**低端口蜜罐；③已部署设备要能自愈，不能只改代码；④出包 `HFishLite1.0.8.fpk`。

**根因（设备实证）**：`config.toml` 在 IPv6 关闭（默认）时被写成 `web_addr = "0.0.0.0:4433"` / `api_addr = "0.0.0.0:4434"`；HFish 3.3.6 用 `"https://127.0.0.1" + api_addr` 拼内置节点上报地址，得到 `https://127.0.10.0.0.0:4434`。设备 `server.log`（`/vol1/@appdata/HFishLite/hfish/logs/server.log`）实录 28 条：`post client data err: Post "https://127.0.10.0.0.0:4434/api/v1/report/data?client_id=f0PrOIijohwVlu0LB5w1Rxlf": dial tcp: lookup 127.0.10.0.0.0: no such host`（11:19:32—11:46:03，异常主机集合仅 `{127.0.10.0.0.0}`）；`clients` 表中内置节点被固化为该非法值、`client_status=0`、`report_time=1970-01-01 08:00:00+08:00`。`server.log` 同时记录 `listen tcp 0.0.0.0:80: bind: permission denied` 与 `listen tcp 0.0.0.0:135: bind: permission denied`，即低端口蜜罐在非 root 下的必然结果。

**改动（1.0.7 → 1.0.8）**：

| 位置 | 改动 | 关键行/函数 |
| --- | --- | --- |
| `app/scripts/common.sh`（同步 `cmd/_shared/common.sh`） | 监听地址统一空 host；收紧 bind 与落盘校验；新增内置节点自愈；低端口策略与日志口径 | `hfish_listen_addr`、`hfish_validate_bind`、`hfish_opt_bind`、`hfish_validate_listen_addr`、`hfish_apply_listen_config`、`hfish_diag_commands`、`hfish_node_expected_server_addr`、`hfish_node_db_files`、`hfish_sqlite_engine`、`hfish_node_addr_bad`、`hfish_node_heal_python`、`hfish_node_heal_sqlite3`、`hfish_heal_node_server_addr` |
| `cmd/main` | `preflight` 增加 host 段必须为空硬校验；`start_app` 在拉起进程前调用自愈 | `preflight`、`start_app`、`ensure_config` |
| `app/scripts/hfish_install.sh` | 安装/升级后自愈；低端口策略改写（不再声称蜜罐已关闭） | `ensure_config`、`lowport policy`、`.lowport_disabled`、`.fpk_state` |
| `cmd/upgrade_callback` | 升级成功后（`--force` 安装脚本之后）再以 `stage=upgrade` 核对一次内置节点地址，保证升级当次即修正 | `main` 中 `hfish_heal_node_server_addr "upgrade"` |
| `cmd/config_callback` | 监听地址与 IPv6 文案按空 host 口径更新，明确拒绝具体 IP | 地址校验失败文案、IPv6 关闭分支输出 |
| `wizard/config` | 网络监听页 tips / 规则 / 提示按 1.0.8 口径；`wizard_bind_addr` 规则收紧为只接受空/`0.0.0.0`/`::`/`[::]` | `pattern`、`message`、`helpText` |
| `wizard/install` | 安装说明写清空 host 写法与低端口蜜罐预期行为 | `helpText` |
| `manifest` | `version=1.0.8`、`desc` 与 `changelog` 追加 1.0.8 段 | `version`、`desc`、`changelog` |

**行为变化**：

1. `config.toml` 恒为 `web_addr = ":4433"`、`api_addr = ":4434"`，与 IPv6 开关无关；关闭 IPv6 时 Go 用 IPv4 通配，实际仍只监听 IPv4。
2. `0.0.0.0:端口`、`[::]:端口`、具体 IP:端口 一律被判非法：`preflight` 拒绝启动、`config_callback` 拒绝落盘、向导规则拦截。
3. 内置节点 `server_addr` 在安装、升级、启动三条路径自动纠正为 `https://127.0.0.1:<api_port>`，多级兜底（`sqlite3` → `python3` → `python`），全不可用时输出 `ERROR node addr heal` 与手工命令，不静默失败。
4. `Tomcat(80)`、`TCP(135)` 蜜罐**保持启用、功能不改**；「蜜罐部分离线」在非 root 运行下属预期，已在 README 4.3、`wizard/install`、网络监听页 tips 中写明处置方式。

**验证（本地）**：沙盒仿真 `clients` 表含非法内置节点 + 一台远端节点，执行自愈后内置节点变为 `https://127.0.0.1:4434`、远端节点保持 `https://10.0.0.5:4434` 不变；第二次执行 `fixed=0`（幂等）；禁用全部引擎时输出 `ERROR node addr heal` 并返回非 0。`hfish_validate_listen_addr` 对 `0.0.0.0:4433`、`[::]:4433`、`192.168.1.10:4433`、`:::4433`、`::` 全部拒绝，对 `:4433`、`:4434` 接受。

## 0.6 1.0.7 文案精简要点（删除「网络监听」页两处括号提示）

**需求**：应用设置 → 运行设置 → 网络监听页面中，两处选项后的括号说明属于冗余提示（页面已有独立 tips 说明与校验提示），按截图红框删除，仅保留选项主标题。

**改动（1.0.6 → 1.0.7）**：

| 位置 | 1.0.6 文案 | 1.0.7 文案 | 改动范围 |
| --- | --- | --- | --- |
| `wizard/config` 第 2 项（`field=wizard_enable_ipv6`，`type=switch`） | `启用 IPv6 监听（默认关闭；开启后 IPv4 与 IPv6 均可访问，建议仅在受控内网开启）` | 「启用 IPv6 监听」 | 仅 `label` 字符串 |
| `wizard/config` 第 3 项（`field=wizard_bind_addr`，`type=text`） | `监听地址（可选，留空或 0.0.0.0 表示全部网卡；可填单个 IPv4 地址限定网卡）` | 「监听地址」 | 仅 `label` 字符串 |

**未改动（逐项核对）**：

- 两个 item 的 `field`（`wizard_enable_ipv6` / `wizard_bind_addr`）、`type`（`switch` / `text`）、`initValue`（`"false"` / `""`）。
- `wizard_bind_addr` 的 `rules[0].pattern`（仍接受空、`0.0.0.0`、`::`、`[::]`、单个 IPv4；仍拒绝 `:::4433`、`1.2.3.4:4433`、`::1`、`[::1]:4433`、主机名、越界端口）与 `message` 校验提示原文。
- 页面两条 `tips`（双栈空 host 说明与端口/蜜罐/验证命令说明）、`stepTitle`「网络监听」、`items` 顺序与数量（4 项）。
- `cmd/config_callback`、`app/scripts/common.sh`、`cmd/main` 的监听地址生成、校验、持久化、`preflight`、`wait_ready` 协议族判定与诊断落盘逻辑，以及 `app/ui/config`、`manifest` 的 `desc` / `service_port`。

**影响面**：仅前端表单标签显示文本变化，功能逻辑与 1.0.6 完全一致；已配置的 IPv6 开关与监听地址取值、升级后行为均不变。

## 0.5 1.0.6 修复要点（开启 IPv6 后应用无法启用：监听地址写成了 `:::4433`）

**现象**：应用设置向导开启「IPv6 监听」并重启应用后，平台弹「无法启用 HFishLite」并回滚，`https://<设备IP>:4433/web/` 拒绝连接；关掉 IPv6 后同一台设备可以正常启用。

**根因（两层）**：

1. **监听地址拼接非法**：1.0.5 及以前，开启 IPv6 时按「IPv6 通配地址 + 端口」直接字符串拼接，得到 `:::4433` / `:::4434`。Go 的 `net.Listen` 对 IPv6 地址要求端口前有中括号，`:::4433` 会被解析成「主机 `:` 加多余冒号」，直接返回 `listen tcp: address :::4433: too many colons in address`；HFish 主程序起不来、端口不监听，平台 120 秒健康检查超时后回滚。该报错只出现在 `fpk-main.log`，平台弹窗只显示「4433 未就绪」，因此旧包上极难定位。
2. **即使写成 `[::]:4433` 也不安全**：`[::]` 是 IPv6 通配地址，是否同时接收 IPv4 取决于套接字选项 `IPV6_V6ONLY`。当设备 `net.ipv6.bindv6only=1` 时只监听 IPv6，而平台 `checkport` / 桌面入口 / 健康检查都走 IPv4（`127.0.0.1` 或 `设备IPv4`），同样表现为「端口在监听但连不上」，超时回滚。

**修复（1.0.5 → 1.0.6）**：

| 问题 | 修复做法 | 代码位置 |
| --- | --- | --- |
| 开启 IPv6 时生成 `:::4433` 之类非法地址 | `hfish_listen_addr <port>` 重写：`ipv6=1` 且监听地址为空/`0.0.0.0`/`::`/`[::]` 时输出 **host 留空的 `:<port>`**（Go 双栈合法写法，与 HFish 官方 `config.init.toml` 的 `":4433"` 一致，Go 对通配地址显式设置 `IPV6_V6ONLY=0`，IPv4 与 IPv6 同时可访问）；`ipv6=0` 时固定输出 `0.0.0.0:<port>`；`ipv6=1` 且填了具体 IPv4 时输出 `<IPv4>:<port>` | `app/scripts/common.sh` |
| 非法地址能一路写进 `config.toml` | 新增 `hfish_validate_listen_addr`（拆 `host:port`）与 `hfish_validate_bind`（只接受空、`0.0.0.0`、`::`、`[::]`、单个 IPv4）；显式拒绝 `:::4433`、`1.2.3.4:4433`（带端口的监听地址）、裸 IPv6（`::1`）、`[::1]:4433`、越界端口（`[::]:70000`）、非数字端口、非法 IPv4；`hfish_set_toml_addr` 写盘前先校验，非法值直接拒绝并返回原因 | `app/scripts/common.sh` |
| 向导能提交非法地址，配置回调会照单写入 | `hfish_opt_bind` 解析 `wizard_bind_addr` 时统一规则（留空→默认全部网卡；`0.0.0.0`/`::`/`[::]`→全部网卡；单个 IPv4→限定网卡；带端口、裸 IPv6、主机名一律拒绝，原因写入 `HFISH_BIND_ERROR`）；`cmd/config_callback` 先算出将落盘的 `web_addr`/`api_addr` 并逐条校验，不合法则中止写入并提示具体原因 | `cmd/config_callback`、`app/scripts/common.sh` |
| 启动后才暴露地址非法，且只有「4433 未就绪」 | `cmd/main` 的 `preflight` 在占用检测后读取 `config.toml` 的 `web_addr`/`api_addr`，用 `hfish_read_toml_addr` + `hfish_validate_listen_addr` 校验，非法则直接拒绝启动并提示「监听地址非法」+ 实际值 + 原因；合法时记录 `preflight` 快照 | `cmd/main` |
| 「端口在监听」不等于「IPv4 与 IPv6 都能连」 | 新增 `hfish_expect_families`（按 `ipv6` 开关与 `hfish_ipv6_support` 给出期望协议族：开启且系统支持 `v4 v6`，否则 `v4`）、`hfish_listen_snapshot`（`ss`/`netstat` 取实际监听地址）、`hfish_port_connect`（`/dev/tcp` 实测 127.0.0.1 与 ::1）、`hfish_listen_families`（`ss` 结果 + 实测校正，得到真实可用协议族）；`wait_ready` 由「端口出现即成功」升级为「期望协议族全部可用才成功」，缺失协议族超过 10 秒宽限即判 `listen-family` 失败；`start_app` 的「已在运行」分支同样按协议族校验，避免把「进程活着但只有 IPv6」当成功 | `app/scripts/common.sh`、`cmd/main` |
| 失败时看不出实际监听与内核开关 | 新增 `hfish_dump_listen_diag <阶段>`：把阶段、期望/实际协议族、实际监听、`net.ipv6.bindv6only`、`ipv6_support`、`config.toml` 全文（脱敏后）写入 `install-debug.log`；`start_app` 失败分支再调用 `hfish_dump_proc_logs "start-failed" 40` 把 `fpk-main.log`/`hfish.log`/`server.log` 尾部一并落盘，弹窗文案给出实际地址、`bindv6only` 值、`config.toml` 中的地址、日志路径与常见原因 | `app/scripts/common.sh`、`cmd/main` |
| 向导文案仍暗示 `::`/`[::]` 可用，用户无从判断 | `wizard/config` 的 IPv6 开关描述改为「空 host 双栈」；监听地址说明与输入校验同步（只接受 IP 或留空、不要带端口、不要写 `:::4433`）；开关开启时追加 `bindv6only=1` 说明与验证命令 | `wizard/config`、`README` 第 4.2 节 |

## 0.4 1.0.5 修复要点（启用 `init` 阶段启动失败并回滚：版本目录 `3.3.7` 不存在）

设备实测证据（飞牛 NAS，HFishLite 1.0.4）：

- `install-debug.log` / `info.log`：安装完成，payload 已部署到 `/vol1/@appdata/HFishLite/hfish/3.3.6`，ELF `e_machine=62`（amd64）校验通过。
- `fpk-main.log` 第 1 行：`2026/12/28 11:19:28 log dir: /usr/share/hfish/logs` —— 进程工作目录由系统硬链 `/usr/share/hfish` 解析而来，而非本应用数据目录。
- `fpk-main.log` 自 11:52:40 起每 5 秒重复：`[WARN] service.go:99: not found version dir[/vol1/@appdata/HFishLite/hfish/3.3.7]` —— 主程序按 `3.3.7` 找版本目录，而目录中只有 `3.3.6`。
- 结尾 `Terminated`；4433 全程未监听；平台等待 120 秒后弹「无法启用 HFishLite」并回滚停止。

**根因（两层，必须同时修）**：

1. **版本状态与部署版本不一致**：HFish 官方升级流程会在数据目录写入 `version` 标记（`{"version":"x.y.z"}`）、`config.toml` 的 `[default] version` 与升级包 `server-<版本>.tgz`。设备上这三处被写成/残留为 `3.3.7`（升级中断，从未生成 `3.3.7` 目录），而实际部署目录是 `3.3.6`。主程序以 `version` 标记为准去找 `hfish/3.3.7`，找不到即空转重试，永不监听。**`3.3.7` 字样来源是数据目录的版本标记与 `server-3.3.7.tgz` 半成品，不是本应用部署的二进制版本。**
2. **启动链路依赖系统路径 `/usr/share/hfish`**：官方 `install.sh` 把 `/usr/share/hfish` 建成指向数据目录的链接（或残留为实体目录），`cmd/main` 只按该路径取二进制、并把日志目录解析成 `/usr/share/hfish/logs`。一旦该路径仍指向旧版本残留（或被上次安装留下的实体目录占据），启动就会隐式使用**非本次部署**的程序，并伴随版本目录错位。

| 问题 | 修复做法 | 代码位置 |
| --- | --- | --- |
| 版本目录按固定/过期版本定位，找不到就空转 | 新增 `hfish_version_dirs` 枚举数据目录下形如 `x.y.z` 的真实版本目录；`cmd/main` 的 `current_version` 只信任**同时具备可用版本目录**的 `version` 标记，否则回落到 `hfish_max_version_dir`（按版本号排序取最大可用目录）；`hfish_dir_has_version` 负责判定目录内 `hfish` 是否可执行/可用 | `app/scripts/common.sh`、`cmd/main` |
| `version` 标记 / `config.toml` 版本与部署目录不一致 | `hfish_align_version_state <ver>` 统一对齐：`hfish_align_version_mark` 用 `hfish_read_version_mark` 读出后仅替换版本值（保留 `date`、`desc` 等其它字段）；`hfish_align_config_version`/`hfish_set_toml_addr` 只在 `[default]` 段内改 `version`，不动其它段；`version.date` 记录改写时间；已一致时跳过（幂等），不一致时写日志并输出 `hfish_version_state_dump`（dirs / mark / config / packages） | `app/scripts/common.sh` |
| 升级中断留下的 `server-<其它版本>.tgz`、陈旧锁文件会反复触发主程序升级 | `hfish_quarantine_orphan_packages` 只把**与部署版本不符**的升级包移入 `${TRIM_PKGVAR}/quarantine`（改名后缀 `.orphan-package`，不删除）；`hfish_clean_stale_locks` 清理无存活进程持有的 `.hfish.lock` / `.server.lock`；正常版本的升级包保留 | `app/scripts/common.sh`、`hfish_align_version_state` |
| 启动可能隐式使用系统路径残留程序 | `verify_manager_binary` 用 `readlink -f` 校验启动程序必须落在 `${HFISH_DATA_DIR}` 内，否则直接拒绝启动并说明"不在本应用数据目录"；随后用 `hfish_sync_top_binary` 以 `${HFISH_DATA_DIR}/<ver>/hfish` 为唯一可信源，按 `sha256` 比对顶层 `${HFISH_DATA_DIR}/hfish`（不一致则复制替换，仅缺执行位则 `chmod 0755`，一致则不重复复制），确保启动的就是本次部署的二进制 | `cmd/main`、`app/scripts/common.sh`、`app/scripts/hfish_install.sh` |
| `/usr/share/hfish` 残留（实体目录 / 指向旧目标的软链） | `hfish_quarantine_system_residue` 只在路径为**非软链、非挂载点**的实体残留时改名隔离到 `${TRIM_PKGVAR}/quarantine`（保留可核查路径），然后由 `ensure_link` 重建为指向本应用数据目录的软链；软链指向其它目标时安装期直接拒绝；安装、官方 `install.sh` 执行后、启动、卸载四个节点均调用 | `app/scripts/common.sh`、`hfish_install.sh`、`hfish_uninstall.sh`、`cmd/main` |
| 安装后官方脚本可能把软链替换为实体目录 | `run_official_install` 之后再次调用 `hfish_align_version_state "install-post-official"` 与 `ensure_link`，确保官方脚本副作用不改变系统路径指向 | `app/scripts/hfish_install.sh` |
| 失败时只有"4433 未就绪"一句，看不出真因 | 启动失败时用 `hfish_runlog_missing_version` 只统计**本次启动新增**日志行（`RUN_LOG_BASE` 记录启动前行数），命中 `not found version dir[...]` 时在错误提示中直接给出缺失版本目录、实际部署版本、启动程序路径、`version` 标记值、`config.toml` 版本值；同时 `hfish_dump_proc_logs "start-failed" 40` 把 `logs/fpk-main.log`、`logs/hfish.log`、`hfish.log`、`server.log` 尾部写入 `install-debug.log`，错误提示注明"主程序日志尾部已写入 install-debug.log" | `cmd/main`、`app/scripts/common.sh` |
| 部署不完整（版本目录缺 `hfish`）仍尝试启动 | `hfish_align_version_state` 在版本目录不存在或缺少可执行 `hfish` 时返回 1 并写日志，`start_app` 据此给出"部署不完整"拒绝启动，而不是进入 120 秒等待 | `app/scripts/common.sh`、`cmd/main` |

## 0. 1.0.4 修复要点（安装阶段 `installer.acquire_package` 退出码 1）

设备侧原报错：`安装脚本在阶段「installer.acquire_package」异常退出(退出码 1)，未返回具体原因`。该阶段对应 `acquire_package` 获取官方 HFish 安装包，1.0.3 及以前所有失败分支都只有一句笼统提示（部分分支只写日志），设备上无法区分"没有 curl/wget"和"DNS 失败"和"证书失败"和"下载被截断"。

| 问题 | 修复做法 | 代码位置 |
| --- | --- | --- |
| 失败原因不可区分：下载、校验、解包、架构检查共 27 个失败点，提示文本雷同 | 引入**原因分类标签**（写在提示语尾部"（分类：XXX）"，同时进 `install-debug.log` 与 `TRIM_TEMP_LOGFILE`），覆盖：`NO_DOWNLOAD_ENGINE`、`REQUIRED_CMD_MISSING`、`NOT_ROOT`、`DIR_NOT_WRITABLE`、`DISK_INSUFFICIENT`、`WRITE_FAIL`、`DOWNLOAD_BUDGET_EXHAUSTED`、`DNS_RESOLVE_FAIL`、`CONNECT_FAILED`、`TLS_CERT_FAIL`、`HTTP_ERROR`、`EMPTY_RESPONSE`、`TIMEOUT`、`NETWORK_FAIL`、`TRANSFER_INCOMPLETE`、`ENGINE_NOT_FOUND`、`PACKAGE_MISSING`、`PACKAGE_UNREADABLE`、`PACKAGE_SIZE_TOO_SMALL`、`PACKAGE_UNTAR_FAILED`、`PACKAGE_NO_INSTALL_SH`、`PACKAGE_VERSION_MISMATCH`、`SHA256_TOOL_MISSING`、`SHA256_MISMATCH`、`BINARY_MISSING`、`OD_MISSING`、`ELF_ARCH_MISMATCH`、`LOCAL_NOT_CONFIGURED`、`LOCAL_PATH_INVALID`、`LOCAL_NOT_FOUND`、`LOCAL_NOT_FILE`、`LOCAL_UNREADABLE`、`LOCAL_PACKAGE_INVALID`、`ACQUIRE_PACKAGE_FAILED` | `app/scripts/common.sh` 的 `hfish_curl_rc_reason`（curl 21 种退出码映射）、`hfish_wget_rc_reason`（wget 9 种）；`app/scripts/hfish_install.sh` 的 `verify_package` / `resolve_local_package` / `acquire_package` |
| 每次下载尝试缺可核对的证据 | 每个通道尝试都记录一行 `ACQUIRE`：`src=<url> engine=curl\|wget dns=[<解析结果>] http=<状态码> remote_ip=<对端 IP> rc=<引擎退出码> bytes=<已下载字节> cost=<耗时秒>s free=<剩余空间 MB> -> <原因分类+说明>`，末尾汇总进失败提示；`curl` 用 `-w '%{http_code} %{remote_ip}'` 取真实状态码与对端地址，`wget -S` 从响应头取最后一次 `HTTP/x.y NNN` | `hfish_download_engine`、`hfish_download_url`、`hfish_dl_record` |
| 只有一种下载工具、只有一条下载源，单点失败即整体失败 | **双通道回退**：同一地址先 `curl`，失败（含"返回 0 字节"）自动换 `wget` 重试；**多源回退**：`hfish_download_bases` 依次给出 向导主源 → 官方默认源 `https://hfish.cn-bj.ufileos.com` → 备用源 `https://hfish.cn-sh2.ufileos.com` → `https://hfish-1253374531.cos.ap-shanghai.myqcloud.com`（去重、保序、过滤非 http(s)），单源失败继续下一个，直到成功或全部失败 | `hfish_download_bases`（common.sh）、`acquire_package` 的 `for base in $(hfish_download_bases)` |
| 离线包 `wizard_package_path` 只当主路径，不可用即直接失败 | 改为**兜底通道**：离线包校验通过 → 直接使用；不可用（未填、不存在、非普通文件、不可读、复制失败、校验失败）只记一条 `ACQUIRE` 记录并继续联网下载，不中止；全部联网通道失败时，提示语明确"离线包 <路径> 亦不可用"或"未提供离线包（向导 wizard_package_path 为空）"，并给出"先下载 `hfish-<版本>-linux-<架构>.tgz`，在向导 `wizard_package_path` 填绝对路径后重试"的可执行动作 | `resolve_local_package`、`acquire_package` 步骤 1/3 |
| 缓存里残留半截包会被反复复用 | 缓存命中前先 `verify_package`（体积/解包/`install.sh`/版本/ELF 架构），不通过即删除并重新获取，日志区分 `cache-hit` 与 `cache-invalid` | `acquire_package` 步骤 0 |
| 目录不可写、磁盘不足与网络失败混在一起 | 下载前做 `DIR_NOT_WRITABLE` 探针（`${TRIM_PKGVAR}/cache` 写测试文件）与 `DISK_INSUFFICIENT` 预检；`verify_package` 的每条失败信息都附带实际字节数、期望阈值（`HFISH_MIN_PACKAGE_BYTES=52428800`，即 50MB）、`tar` 退出码与当时剩余空间 | `hfish_download_url`、`verify_package`、`check_disk` |
| 超时没有边界，平台侧只看到 137/143 | 明确的超时预算链：`--connect-timeout 30s`、`--max-time 600s`、`--retry 2`、下载总预算 `HFISH_DOWNLOAD_TOTAL_BUDGET=900s`，预算剩余不足 60s 时不再发起新通道并记 `DOWNLOAD_BUDGET_EXHAUSTED`；`curl` 超时归 `TIMEOUT`（rc 28）、`wget` 网络故障归 `NETWORK_FAIL`（rc 4） | `common.sh` 顶部 `HFISH_DOWNLOAD_*` 常量、`hfish_download_url` |

## 0.3 1.0.3 修复要点（安装前检查阶段找不到公共脚本）

| 问题 | 修复做法 | 代码位置 |
| --- | --- | --- |
| 设备手动安装提示"应用包内缺少 scripts/common.sh，无法执行安装前检查"，并列出已尝试路径：`/vol1/@appcenter/HFishLite/scripts`、`…/payload/cmd/../app/scripts`、`…/payload/cmd/../scripts`、`…/payload/cmd/../target/scripts` | **根因**：`install_init` 在"应用文件安装前"执行，此时 `${TRIM_APPDEST}` 仍是上一版本/空目录，`scripts/` 并不存在；而本工程 `app/` 目录被 `fnpack` 封装为包内 `app.tgz`，安装前检查阶段尚未解包展开，故 `cmd/../app/scripts`、`cmd/../scripts`、`cmd/../target/scripts` 全部落空。**修复**：改为 bootstrap 定位函数 `hfish_locate_common`，按优先级依次探测：① `cmd/_shared/common.sh`（随包独立副本，不依赖解包，命中率最高）② `${TRIM_PKGINST_TEMP_DIR}` / `${TRIM_TEMP_TPKFILE}` 等安装临时解包目录下的 `payload/app/scripts`、`payload/scripts`、`app/scripts`、`scripts` ③ 包根 `app/scripts`、`scripts` ④ 已安装目标 `${TRIM_APPDEST}/scripts`、`${TRIM_PKGTARGET}/scripts`、`target/scripts` ⑤ `${TRIM_PKGVAR}/.pkgscripts/scripts` 缓存 ⑥ `app.tgz` 存在时解压兜底到 `${TRIM_PKGVAR}/.pkgscripts` | `cmd/install_init`、`cmd/install_callback`、`cmd/main`、`cmd/upgrade_init`、`cmd/upgrade_callback`、`cmd/config_init`、`cmd/config_callback`、`cmd/uninstall_init` 的 `hfish_locate_*` 引导段；新增 `cmd/_shared/common.sh`（`app/scripts/common.sh` 逐字节副本） |
| 失败提示只有"已尝试路径"清单，看不出每个候选为什么没命中 | 每个候选都记录检测结果（`存在/缺失/非目录/解包失败/缺少附加脚本`），统一汇总到 `${HFISH_LOCATE_TRIED}` 与 `install-debug.log`；失败时逐行打印"候选路径 + 检测结论"，并写入 `${TRIM_TEMP_LOGFILE}`（应用中心安装失败时用户可见） | 同上，`hfish_locate_common` / `hfish_locate_try` / `hfish_locate_try_tgz` |
| 需要 `hfish_install.sh`/`hfish_uninstall.sh` 的脚本只拿到 `common.sh` | 定位时支持"必须同目录存在附加脚本"的要求（`install_callback`、`upgrade_callback` 要求 `hfish_install.sh`，`uninstall_init` 要求 `hfish_uninstall.sh`）；若只找到仅含 `common.sh` 的目录，则回退到包内 `app.tgz` 解包出来的完整 `scripts/` 目录 | 同上 |

## 0.1 1.0.2 修复要点（安装失败根因 + 低版本兼容）

| 问题 | 修复做法 | 代码位置 |
| --- | --- | --- |
| 安装阶段提示"执行脚本出错且原因未知"，平台侧无有效错误输出 | **根因**：HFish 官方 `install.sh` 会用 `ps aux \| grep "/hfish" \| kill -9` 清理 HFish 进程；本工程的安装脚本名为 `hfish_install.sh`，其进程命令行含小写 `/hfish` 子串（`…/scripts/hfish_install.sh`），官方脚本执行时把**安装脚本自身**一起杀掉（SIGKILL → 退出码 137，`trap` 不生效 → 平台只显示未知错误）。**修复**：新增 `guard_self_path`，安装脚本启动第一步把执行主体复制到不含 hfish 字样的中性临时目录（优先 `${TRIM_PKGTMP}/.fnsetup`，回落 `/tmp/.fnsetup`、`/var/tmp/.fnsetup`，必要时 `mktemp -d …/.fnsetup.XXXXXX`），连同 `common.sh` 一起复制后 `exec bash <中性目录>/step.sh` 重新执行；副本绝对路径写入 `${TRIM_PKGVAR}/.neutral_run_dir`，由 `EXIT`/`TERM`/`INT`/`HUP` trap 统一清理（只删 `*.fnsetup` 形态且路径不含 hfish 的目录） | `app/scripts/hfish_install.sh` 的 `guard_self_path` / `hfish_cleanup_hook`；`app/scripts/common.sh` 的 `hfish_path_has_hfish` / `hfish_neutral_dir` / `hfish_cleanup_neutral_dir` / `hfish_run_cleanup_hook` |
| 中性路径迁移本身失败时无人知晓 | 迁移的每一步都做真实校验：目录必须存在、可写、路径不含 hfish；`common.sh` 与自身复制失败即判失败并输出可读原因（提示官方脚本会按 hfish 杀进程、副本是必要条件），不再静默 `return 0`；`HFISH_SELF_GUARDED=1` 防重复迁移 | 同上，`guard_self_path` 内 |
| 失败时无法定位 | 固定诊断日志 `${TRIM_PKGVAR}/install-debug.log`：记录时间戳、PID、阶段（`HFISH_STAGE`）、TRIM 变量、命令可用性、4433/4434 端口占用、`/usr/share/hfish` 状态、信号与退出码；所有失败提示末尾统一追加该日志路径 | `app/scripts/common.sh` 的 `hfish_diag` / `hfish_diag_*` / `hfish_trap_*`；`cmd/install_init`、`cmd/install_callback` |
| 低版本系统无法安装（提示"仅适用于系统 1.2.1200 及以上版本"） | `manifest` 收敛：`os_min_version` 由 `1.2.1200` 降为 `0.0.1`（与同机可安装的 `hfish-all` 一致），`service_port` 由 `4433,4434` 改为单端口 `4433`（多端口属 1.2.1200 及以上能力）；4434 仍由 HFish 自身监听，只是不再由 manifest 声明与检测 | `manifest`、`wizard/config` 的 tips、`README.md` 第 9、11 节 |

## 0.2 1.0.1 审核整改要点（对应审核意见三条）

| 审核意见 | 整改做法 | 代码位置 |
| --- | --- | --- |
| 管理台与业务 API 不得由 root 长驻，应降为应用专属低权限用户 | 业务进程一律 `runuser` 到应用专属用户 `HFishLite` 启动；启动前先回收 root 残留、拒绝 UID 0 用户启动；`status` 检测到 root 残留直接判失败；删除 `nobody` 回退（用户缺失直接失败，避免共用通用账号） | `cmd/main` 的 `start_app` / `reclaim_root_residue` / `status_app`、`app/scripts/hfish_install.sh` 的 `ensure_service_user` |
| 低端口蜜罐特权操作不得由主二进制承担，不得 setcap 提权 | 移除对 `hfish`、`server` 的全部 `setcap`，并用 `setcap -r` 清掉历史遗留能力；低端口蜜罐（<1024）默认不启用，策略写入 `${TRIM_PKGVAR}/.lowport_disabled`，README 与向导说明显式开启方式与风险 | `app/scripts/hfish_install.sh` 的 `lowport_policy` / `apply_permissions` |
| 默认不得暴露公网 IPv6，且向导需提供有效控制项 | 默认显式写 `web_addr="0.0.0.0:4433"`、`api_addr="0.0.0.0:4434"`，IPv6 关闭时把 `::` 强制回落为 `0.0.0.0`；应用设置向导新增「启用 IPv6 监听」开关与「监听地址」输入，写入 `.fpk_state` 持久化，安装/启动/配置三阶段按同一策略重写配置 | `app/scripts/common.sh` 的 `hfish_opt_ipv6` / `hfish_opt_bind` / `hfish_listen_addr` / `hfish_apply_listen_config`、`wizard/config`、`cmd/config_callback` |
| （审核未列，但同类隐患）root 进程残留与假“已运行” | 进程识别改为按 `/proc/<pid>/exe` 的 realpath 落在数据目录判定，覆盖 `/usr/share/hfish` 软链启动路径；PID 文件必须通过 exe 归属校验才认可；官方 `install.sh` 启动后强制回收并校验无 root 残留 | `app/scripts/common.sh` 的 `hfish_pid_matches` / `hfish_find_pids` / `hfish_find_root_pids` / `hfish_terminate_pids`、`cmd/main` 的 `running_pid` / `stop_app` |

## 1. 三个核心功能与实现位置

| 功能 | 实现方式 | 主要文件 |
| --- | --- | --- |
| ① 安装时按系统架构执行对应 HFish 安装命令 | `cmd/install_init` 做前置检查（root、目录、架构、网络工具、可选本地安装包），`cmd/install_callback` 调用 `app/scripts/hfish_install.sh`：`uname -m` 判定 `amd64/arm64` → 下载或读取本地 `hfish-<版本>-linux-<架构>.tgz` → 可选 SHA256 校验 → 包内结构与 ELF `e_machine` 架构二次校验 → 解压部署到数据目录 → 先写入仅 IPv4 的监听配置 → 在数据目录内执行官方 `bash ./install.sh` → 回收官方脚本副作用与 root 残留进程 → 目录归属降权给 `HFishLite` + 清除文件能力（不授予 setcap） | `cmd/install_init`、`cmd/install_callback`、`app/scripts/hfish_install.sh`、`app/scripts/common.sh` |
| ② 飞牛桌面点击图标打开 HFish 管理页面 | `app/ui/config` 声明 `type="url"` 的桌面入口，拼接为 `https://<NAS地址>:4433/web/`；`manifest` 的 `desktop_uidir=ui`、`desktop_applaunchname=HFishLite.main` 指定入口目录与入口名 | `app/ui/config`、`app/ui/images/icon_64.png`、`app/ui/images/icon_256.png`、`manifest` |
| ③ 应用中心卸载时自动执行 HFish 卸载命令 | `cmd/uninstall_init` 在移除应用文件前调用 `app/scripts/hfish_uninstall.sh`：停止 HFish 进程、清理 crontab 守护项、撤销 `/etc/profile` 追加行、解除 `/usr/share/hfish` 软链、按向导开关决定是否删除数据；`cmd/uninstall_callback` 兜底清理 `/usr/share/hfish` 残留 | `cmd/uninstall_init`、`cmd/uninstall_callback`、`app/scripts/hfish_uninstall.sh` |

安装完成后服务启停由 `cmd/main`（`start` / `stop` / `status`）负责，`manifest` 中 `ctl_stop=true`。

## 2. 目录结构

```
hfish-lite/
├── manifest                     # 飞牛应用元信息（key=value 线性格式，无扩展名）
├── ICON.PNG                     # 应用图标 64px（应用中心/包根）
├── ICON_256.PNG                 # 应用图标 256px
├── config/
│   ├── privilege                # 运行身份声明：run-as=root（仅一次性安装/卸载集成），包用户/组 HFishLite
│   └── resource                 # 共享目录声明（本应用不使用共享目录）
├── cmd/                         # 生命周期脚本（由飞牛在对应阶段调用）
│   ├── install_init             # 安装前置检查
│   ├── install_callback         # 执行 HFish 安装命令
│   ├── upgrade_init             # 升级前置检查
│   ├── upgrade_callback         # 备份旧程序 → 重跑安装命令 → 失败回滚
│   ├── config_init              # 配置阶段前置（无操作）
│   ├── config_callback          # 校准 config.toml 监听地址与端口
│   ├── uninstall_init           # 执行 HFish 卸载命令
│   ├── uninstall_callback       # 卸载收尾（/usr/share/hfish 残留清理）
│   └── main                     # 服务管理：start / stop / status
├── wizard/                      # 向导（JSON 数组，字段名即环境变量名）
│   ├── install                  # 安装向导
│   ├── upgrade                  # 升级向导
│   ├── uninstall                # 卸载向导
│   └── config                   # 应用设置向导
└── app/                         # 打包为 app.tgz，安装后解压到 ${TRIM_APPDEST}
    ├── scripts/
    │   ├── common.sh            # 公共变量与函数（路径、日志、架构、端口探测）
    │   ├── hfish_install.sh     # 安装/升级主流程（按架构执行官方安装命令）
    │   └── hfish_uninstall.sh   # 卸载主流程（停止、回滚副作用、解除软链、可选清数据）
    └── ui/
        ├── config               # 桌面入口定义
        └── images/
            ├── icon_64.png
            └── icon_256.png
```

## 3. manifest 关键字段

```
appname                    = HFishLite
version                    = 1.1.0
display_name               = HFish 蜜罐（轻量版）
source                     = thirdparty
platform                   = all
os_min_version             = 0.0.1
desktop_uidir              = ui
desktop_applaunchname      = HFishLite.main
service_port               = 4433
checkport                  = true
ctl_stop                   = true
disable_authorization_path = true
```

- `service_port=4433`：**只声明管理台单端口**（不加引号、逗号分隔多端口属 1.2.1200 及以上能力）。节点通信端口 4434 由 HFish 自身监听，不在 manifest 声明范围内，需从外部访问时由用户在系统防火墙自行放行；低版本系统不会检测 4434 占用，安装前需自行确认其空闲。`checkport=true` 表示启动前检查 4433 占用，被占用会阻止启动。
- `os_min_version=0.0.1`：与同机可安装的 `hfish-all` 保持一致，使 1.2.1200 以下版本的飞牛系统也能安装。降版本的前提是本工程不使用 1.2.1200 才提供的能力：`service_port` 不再写多端口、不写向导变量、不使用 `TRIM_SYS_TIMEZONE`；`wizard/config`、`install`、`uninstall`、`upgrade` 与 `switch` 类型在低版本同样可用。
- `disable_authorization_path=true`：应用自身完成鉴权（HFish 自带登录 + 入口 `allUsers=false`），不使用系统统一鉴权路径。
- 构建时 `fnpack` 会自动补写 `checksum` 字段并对齐排版，包内 `manifest` 与工程内的字段集合一致（仅格式差异）。
- `desc` / `changelog` 口径（1.0.10 起）：`desc` 为应用中心展示的一句话介绍，压缩控制在 **300 字以内**，只写用户需要知道的事（用途、按架构联网获取官方包、`HFishLite` 低权限运行、管理台 4433 与节点通信 4434、默认监听全部网卡且可在应用设置里选网卡、低端口蜜罐显示「蜜罐部分离线」属预期、卸载保留数据与配置），不再罗列实现细节与历史修复；`changelog` **只保留当前版本一条**，不累积历史条目，内容为本版本面向用户的改动（1.0.10：删除「127.0.0.1（仅本机访问）」候选、精简应用介绍与更新说明、安装/升级向导各字段补引导说明）。历史版本变更记录改为放在本 README 的「变更要点」章节，不占 `manifest` 长度。

### 3.1 低版本系统的功能边界

| 能力 | 1.2.1200 及以上 | 1.2.1200 以下（本包已按此收敛） |
| --- | --- | --- |
| `service_port` 多端口 | 支持 | 不支持，因此只声明 4433 |
| 4434 端口占用检测 | 若在 `service_port` 中声明则检测 | 不检测，需用户自行确认 4434 空闲 |
| 向导变量（`${wizard_xxx}` 写入 manifest） | 支持 | 不支持，本工程 manifest 不含向导变量 |
| `TRIM_SYS_TIMEZONE` | 支持 | 不可用，本工程不使用 |
| 应用设置向导（`wizard/config`、`switch`） | 支持 | 可用（本工程依赖的基础能力） |

### 3.2 版本号（`version`）字段的格式规则与出处

查证范围：项目知识库「飞牛fnOS开发者文档」（`event_id 44`，成员文件 1 个，文本可检索 1/1 个文件）。

| 结论 | 文档依据（原文/内容） | 出处 |
| --- | --- | --- |
| 用途：标识应用版本 | "`version`：应用版本，例如 `1.0.0` 或 `2.1.3-beta`。" | event_id 44 ›《飞牛fnOS开发者文档_全量记录.md》片段 49（Manifest 章节；来源 `https://developer.fnnas.com/docs/core-concepts/framework`，抓取于 2026-12-18） |
| 段数：官方示例均为三段式「主.次.修订」，可附加 `-预发布` 后缀；**未见四段式（如 `1.0.2.1`）的示例或说明** | 同上；其他示例为 `version=0.0.1`、`version=1.0.0` | 片段 49、片段 111（Notepad 示例）、片段 125（Hello Docker 示例） |
| 长度与字符集：文档**未给出**明确长度上限、字段正则或校验规则 | Manifest 字段说明只给示例，未列长度/正则约束；三次库内检索（version 格式、升级版本比较、打包前校验）均未命中此类条款 | 片段 49；片段 140；片段 43 |
| 打包校验：仅要求 manifest 存在且含必要字段 | "manifest \| 文件 \| 存在，并包含必要字段" | 片段 140（fnpack 打包检查） |
| 上架要求：版本必须正确 | "应用包名、平台、版本和系统要求正确" | 片段 43（上架前检查清单） |

取值决策：文档未声明支持四段、也无四段示例，为避免引入平台未承诺的格式（可能被 `fnpack` 校验或应用中心版本比较拒绝），**本工程保持三段式，且每段只允许一位数字（满 9 进 1，当前 `1.1.0`），不使用 `1.0.10.1` 之类四段写法，也不使用 `1.0.10`、`1.0.11` 这类两位段位**；版本区分靠 manifest 的 `version` + 产物文件名 `HFishLite<版本>.fpk` 实现。后续若需更强的区分度，可用文档明确给出示例的预发布后缀形式（如 `1.0.3-beta`、`1.0.3-rc1`）。

## 4. 生命周期脚本与运行身份

- `config/privilege` 声明 `run-as: root`，**root 只承担一次性系统集成**：安装阶段执行 HFish 官方 `install.sh`（写 `/etc/profile`、写 crontab、创建并管理 `/usr/share/hfish` 软链）、把数据目录 `chown` 给 `HFishLite`；卸载阶段停止残留进程、回滚上述系统级副作用。`cmd/install_callback`、`cmd/uninstall_init` 会显式检查 `id -u`。
- **管理台与业务 API 不以 root 长驻**：`cmd/main start` 一律以应用专属用户 `HFishLite` 启动（`runuser -u HFishLite`，无 `runuser` 时用 `su`），并在启动前做三道约束：
  1. `reclaim_root_residue`：先终止所有以 UID 0 运行的 HFish 进程（官方 `install.sh` 遗留、历史版本 root 启动），无法彻底回收则中止启动，避免 root 继续对外服务；
  2. 用户不存在直接失败，**不回退 `nobody`**（避免与其它应用共用通用账号扩大影响面）；
  3. `id -u HFishLite == 0` 直接失败。
- `cmd/main status` 若发现 HFish 进程 UID 为 0，输出“root 残留不符合要求”并以退出码 `3` 报未就绪，提示重启应用以回收。
- **不向主二进制授予任何文件能力**：安装脚本不再对 `hfish`、`server` 执行 `setcap cap_net_bind_service=+ep`，反而用 `setcap -r` 清除历史遗留能力（详见第 4.3 节）。
- 进程归属判定统一按 `/proc/<pid>/exe` 的 realpath 是否落在 `${TRIM_PKGVAR}/hfish` 下，见第 4.4 节。
- 失败信息统一写入 `$TRIM_TEMP_LOGFILE`（应用中心可见），运行日志写入 `${TRIM_PKGVAR}/info.log`。
- `cmd/main` 退出码约定：`0` 运行中，`3` 未运行/未就绪，`1` 参数错误。

### 4.1 运行身份一览

| 阶段 | 身份 | 说明 |
| --- | --- | --- |
| 安装 / 升级 / 卸载生命周期脚本 | `root`（`run-as: root`） | 需要写 `/etc/profile`、crontab、`/usr/share/hfish`、`chown` 数据目录 |
| HFish 管理台 4433 / 节点通信 4434 / 全部蜜罐端口 | `HFishLite`（非 root） | `cmd/main start` 通过 `runuser` 降权启动，唯一常驻业务进程 |
| 官方 `install.sh` 启动的临时进程 | `root`（短暂） | 安装后立即被 `recover_side_effects` 回收，回收不净即安装失败 |
| 桌面入口 | 无进程 | `app/ui/config` 仅是一个 HTTPS 链接 |

### 4.2 网络监听与 IPv6 策略（1.1.9 起监听地址固定「自动（全部网卡）」；1.2.0 起 IPv6 为勾选框、取值为汉字「关闭 / 开启」）

- **当前口径（1.2.0）**：安装向导与应用设置均不展示「监听地址」，`wizard_bind_addr` 固定按 `auto`、`wizard_bind_custom` 固定为空，`hfish_install.sh` 入口显式置值并记日志；IPv6 由勾选框 `wizard_enable_ipv6` 控制，未勾选取值为「关闭」、勾选为「开启」。安装向导与应用设置均只保留这一项可控字段。
- **管理台 `web_addr` 三种形态（1.0.9 历史，供回看）**：选择「自动（全部网卡）」时写 host 留空的 `web_addr = ":4433"`（与 HFish 官方 `config.init.toml` 一致，IPv6 关闭时 Go 用 IPv4 通配）；选择本机某块网卡的 IPv4（或手动填写地址，含 `127.0.0.1`）时写 `web_addr = "<IP>:4433"`，只在该地址上提供管理台。**节点通信 `api_addr` 恒为 `":4434"`**，不随选择变化。
- **为什么 `api_addr` 必须保持空 host（1.0.8 根因，1.0.9 沿用）**：HFish 3.3.6 内部用 `"https://127.0.0.1" + api_addr` 拼内置节点的心跳上报地址与登录地址。1.0.7 及以前关闭 IPv6 时写入 `0.0.0.0:4434`，拼接结果为 `https://127.0.10.0.0.0:4434`（`127.0.0.1` 与 `0.0.0.0` 首尾粘连），设备 `server.log` 实录：`post client data err: Post "https://127.0.10.0.0.0:4434/api/v1/report/data?client_id=...": dial tcp: lookup 127.0.10.0.0.0: no such host`（11:19:32—11:46:03 共 28 条），内置节点因此长期离线。写 `":4434"` 后拼接结果为 `https://127.0.0.1:4434`，正常。**因此 1.0.9 允许 `web_addr` 带本机 IPv4，但 `api_addr` 一旦带 host 仍会被拒绝落盘**。
- 安装、启动、配置三个时机都会调用 `hfish_apply_listen_config` 按当前策略重写监听地址，避免升级或历史配置把旧的 `[::]`/`:::4433` 写法带回 `config.toml`。
- 开启 IPv6 后写入 **Go 双栈合法写法（host 留空）**：`web_addr = ":4433"`、`api_addr = ":4434"`，与 HFish 官方 `config.init.toml` 一致。Go 对通配地址建立监听时会显式设置 `IPV6_V6ONLY=0`，因此 IPv4 与 IPv6 同时可访问；系统没有 IPv6 时自动退化为仅 IPv4。
- 1.0.5 及以前开启 IPv6 时把地址拼成 `:::4433` / `:::4434`（IPv6 通配 `::` 直接接端口、缺中括号），Go `net.Listen` 返回 `too many colons in address`，HFish 不监听端口，平台 120 秒健康检查超时后回滚；即使写成 `[::]:4433`，在 `net.ipv6.bindv6only=1` 的设备上也只监听 IPv6，平台走 IPv4 的健康检查同样连不上。**这两种写法在 1.0.6 中被显式拒绝。**
- 监听地址校验（1.0.9）：
  - `hfish_validate_bind`：输入侧接受 `auto`/空/`0.0.0.0`/`::`/`[::]`（均规范化为空 host，即「自动」），以及**具体 IPv4**（原样返回，表示只绑定该地址）；拒绝 IPv6 字面量（`::1`、`fe80::1`）、带端口写法（`1.2.3.4:4433`）与非法八位组；
  - `hfish_web_listen_addr`：按选择生成 `":4433"` 或 `"<IP>:4433"`；`hfish_api_listen_addr`：恒为 `":4434"`；
  - `hfish_validate_listen_addr`：`web_addr` 接受 `":4433"` 与**本机 IPv4** 的 `"<IP>:4433"`（非本机地址、`0.0.0.0:4433`、`[::]:4433`、`:::4433`、越界端口一律拒绝）；`api_addr` 仍要求 host 段为空（带 host 直接拒绝并说明会让 HFish 拼出无法解析的上报地址）；
  - `hfish_set_toml_addr` 写盘前拦截，`cmd/config_callback` 对即将落盘的 `web_addr`/`api_addr` 逐条校验（失败提示附带当前可用网卡 IPv4 列表），`cmd/main` 的 `preflight` 按 `web_addr`/`api_addr` 各自规则校验并写入 `install-debug.log`；`hfish_expect_families` 在绑定具体网卡时只要求 IPv4 协议族就绪。
- 应用设置向导「运行设置」（1.0.9）：
  - `wizard_enable_ipv6`（switch，默认 `"false"`）：是否启用 IPv6 监听；
  - `wizard_bind_addr`（select，默认 `auto`）：`auto` = 自动（全部网卡）、`<IP>` = 本机某块网卡、`custom` = 手动填写；候选列表由安装/升级/保存/启动时注入（见下条）。**1.0.10 起不再提供 `127.0.0.1` 候选**，需要仅本机访问时用下面的 `wizard_bind_custom` 手动填 `127.0.0.1`（后端校验照常接受该地址）；
  - `wizard_bind_custom`（text，仅 `wizard_bind_addr=custom` 时生效）：手填 IPv4，留空则回退「自动」，只接受 IPv4 且不允许带端口；
  - 网卡候选注入：`hfish_inject_bind_options` 枚举本机 IPv4（`hfish_iface_ipv4_map` 得到 `IP 网卡名`）后用 python3/python 原子重写 `wizard/config` 中 `wizard_bind_addr.options`，固定保留「自动（全部网卡）」与「手动填写网卡地址…」（1.0.10 起删除 `127.0.0.1` 静态候选），中间插入各网卡 `<IP>（<网卡名>）`；调用时机为安装成功（`cmd/install_callback`）、升级成功（`cmd/upgrade_callback`）、保存设置（`cmd/config_callback`）与每次启动（`cmd/main`）。控件本身不支持在页面加载时枚举网卡，故采用「写入候选 + 每次保存/启动刷新」方案；缺少 python 解释器或 `wizard/config` 结构不符时只记 warn，页面退回静态候选（自动/手动填写）+ 手动填写兜底，不阻断安装与启动。
- 启动自愈 `hfish_heal_bind_addr`（1.0.9）：启动时若所选网卡 IPv4 已不在本机（网卡下线、DHCP 换址），自动回退「自动（全部网卡）」，清向导变量与状态文件的 `bind_addr`（写回 `0.0.0.0`）、记录 `bind heal[start]` 日志，并把该地址写入 `${TRIM_PKGVAR}/.bind_fallback`；若平台随后又把同一个旧 `wizard_bind_addr` 注入到生命周期脚本，`hfish_opt_bind` 命中该标记仍按「自动」处理，避免反复回退与 `cannot assign requested address`；用户在设置页保存新的监听选择时清除该标记。
- 两个开关写入 `${TRIM_PKGVAR}/.fpk_state`（`ipv6=`、`bind_addr=`）持久化；`cmd/config_callback` 提交时立即重写 `config.toml`，并打印实际写入的 `web_addr`/`api_addr`、当前 `bindv6only`、`ipv6_support` 与双栈说明，提示重启应用生效。
- 开关语义（1.0.9）：「自动」时 `config.toml` 恒为 `":4433"`/`":4434"`，`ipv6=0`（默认）时 Go 使用 IPv4 通配、只监听 IPv4 不暴露 IPv6，`ipv6=1` 时由 Go 建立 IPv4+IPv6 双栈；选择具体网卡或手动填写地址时 `web_addr` 变为 `"<IP>:4433"`，此时只监听该 IPv4 地址，IPv6 开关只影响 `api_addr` 侧的协议族语义，管理台不再对外暴露 IPv6。
- 启动前 `preflight` 校验 `config.toml` 中 `web_addr`/`api_addr` 是否合法；`wait_ready` 按策略同时校验 IPv4 与 IPv6 是否真的可连（`ss`/`netstat` 快照 + `/dev/tcp` 双栈实测校正），不满足时把 `bindv6only`、期望/实际协议族、实际监听地址、`config.toml` 全文与主程序日志尾部写入 `install-debug.log`。

**IPv6 开启前后的实际效果与验证方法**：

| 状态 | `config.toml` | `ss -ltnp` 预期 | 验证命令 |
| --- | --- | --- | --- |
| 关闭（默认） | `web_addr = ":4433"`、`api_addr = ":4434"`（Go 按 IPv4 通配） | `0.0.0.0:4433`、`0.0.0.0:4434` | `curl -k -I https://127.0.0.1:4433/web/` 通；`curl -k -g -I "https://[::1]:4433/web/"` 不通（IPv6 未开放） |
| 开启 | `web_addr = ":4433"`、`api_addr = ":4434"` | `*:4433` 或 `[::]:4433`（Go 双栈） | `curl -k -I https://127.0.0.1:4433/web/` 与 `curl -k -g -I "https://[::1]:4433/web/"` **都应返回 `HTTP/...`**；`ss -ltnp \| grep -E ':4433|:4434'` 中端口不应只出现 IPv6 |
| 指定网卡（某网卡 IPv4，1.0.9；1.0.10 起仅本机需在手动项填 `127.0.0.1`） | `web_addr = "192.168.1.10:4433"`、`api_addr = ":4434"` | `192.168.1.10:4433`、`0.0.0.0:4434` | 用该地址访问管理台通、用本机其他 IPv4 访问不通；`api_addr` 不受影响，内置节点仍走 `https://127.0.0.1:4434` |

- `cat /proc/sys/net/ipv6/bindv6only` 只用于解释行为：Go 在双栈监听时会显式把 `IPV6_V6ONLY` 置 0，因此**不需要**把该内核参数改成 0；若设备上出现「只有 IPv6 能连」，说明 `config.toml` 被手工改成了 `[::]:4433`，请恢复为 `":4433"`；若出现「内置节点离线」，先用 `grep -n 'api_addr\|web_addr' /vol1/@appdata/HFishLite/hfish/config.toml` 确认是否为 `0.0.0.0:端口` 旧写法（旧包升级后的残留），到应用设置里重新保存一次网络监听配置即可自动纠正为 `":端口"`，随后按 4.2.1 观察自愈日志。
- 防火墙放行时，IPv6 需单独放行 4433/4434（`ip6tables`/`nft` 与 IPv4 规则相互独立），否则 IPv6 侧仍可能被拦截。

### 4.2.1 内置节点上报地址自愈（1.0.8 新增）

历史缺陷只改 `config.toml` 不会修好已部署设备：内置节点上一次成功上报时，非法地址已被写进数据库 `clients.server_addr`，重启只重写 `config.toml`，数据库里的旧值仍会让心跳继续打向 `127.0.10.0.0.0`。因此 1.0.8 在**安装、升级（`--force` 复用同一安装脚本）与启动**三条路径都加了自愈，**全部在拉起 HFish 进程之前执行**。

- 入口：`hfish_heal_node_server_addr <stage>`（`app/scripts/common.sh`，`cmd/_shared/common.sh` 为同内容镜像）
  - 调用点（三处，均在拉起 HFish 进程之前或升级完成后立即执行）：
  - `app/scripts/hfish_install.sh` 的 `ensure_config()` 之后 → `stage=install`（覆盖首次安装与 `--force` 升级安装）；
  - `cmd/upgrade_callback` 的 `main()` 中 `bash hfish_install.sh --force` 成功之后 → `stage=upgrade`（升级当次再核对一次，旧库记录不必等下次启动）；
  - `cmd/main` 的 `start_app()` 中 `verify_manager_binary` + `ensure_config` 之后 → `stage=start`（每次启动兜底）。
- 期望值：从当前 `config.toml` 读 `api_addr` 端口（默认 4434），期望 `server_addr = https://127.0.0.1:<api_port>`，与 HFish 自身的拼接规则 `"https://127.0.0.1" + api_addr` 保持一致。
- 目标数据库：在 `${TRIM_PKGVAR}/hfish` 下 `find -maxdepth 3` 查找 `*.db` / `*.sqlite` / `*.sqlite3`（覆盖 `hfish/3.3.6/*.db` 与 `hfish/database/*.db` 两种布局），找不到时只记日志并跳过。
- 非法判定（`hfish_node_addr_bad`）：空值、无 `http(s)://` 前缀、IPv4 不是四段或某段 > 255（`127.0.10.0.0.0`）、含通配 `0.0.0.0`、端口非法、裸 IPv6 等 → 判定非法；另外内置节点值与期望值不一致（`stale`）也一并纠正。**只改内置节点那一行**（`client_name='内置节点'` 或 `client_id` 命中 `settings.clientId`），远端节点一律不动。
- 多级兜底：`sqlite3` 命令行 → `python3`（`sqlite3` 模块）→ `python`（`sqlite3` 模块）；引擎探测见 `hfish_sqlite_engine`。
- 失败不静默：全部引擎不可用或写入失败时输出 `ERROR node addr heal:` 并附可直接复制执行的手工命令（`sqlite3 <db> "UPDATE clients SET server_addr='https://127.0.0.1:4434' WHERE client_name='内置节点';"`）与数据库定位命令；自愈失败**不阻塞**应用启动（记 `warn` 并提示按 `${HFISH_INSTALL_LOG}` 中 `node addr heal` 日志手工处理），避免因为修数据把应用起不来。
- 幂等：第二次运行 `fixed=0`，不重复写库。

**日志关键字**（`${TRIM_PKGVAR}/info.log`，同时进 `install-debug.log` 与 `fpk-main.log`）：

| 关键字 | 含义 |
| --- | --- |
| `node addr heal: stage=<install\|upgrade\|start> engine=<sqlite3\|python3\|python\|none> expected=https://127.0.0.1:4434 dbs=[...]` | 自愈开始，列出引擎、期望值与命中的数据库 |
| `node addr heal: db=<路径> fix client_id=... name=内置节点 old=https://127.0.10.0.0.0:4434 reason=bad-ipv4 new=https://127.0.0.1:4434` | 实际修正了一条记录，`reason` 取值 `bad-ipv4` / `wildcard` / `empty` / `no-scheme` / `stale` |
| `node addr heal: db=<路径> done rows=1 fixed=1` | 单个库处理完毕，`rows` 为 `clients` 行数、`fixed` 为修正数 |
| `node addr heal: end stage=install dbs=1 fixed=1 errors=0` | 整体结束汇总 |
| `node addr heal: stage=... database not found under ... (skipped)` | 未找到数据库（HFish 尚未首次初始化），跳过 |
| `ERROR node addr heal: ...` | 无可用引擎或写入失败，附手工处置命令 |

**设备验证**：升级到 1.0.8 后执行 `grep -n 'node addr heal' /vol1/@appdata/HFishLite/info.log | tail -20`，应看到 `fix ... reason=bad-ipv4 ... new=https://127.0.0.1:4434`；再 `grep -c 'no such host' /vol1/@appdata/HFishLite/hfish/logs/server.log`（升级后新日志段）应为 0，控制台内置节点恢复在线。

### 4.3 低端口蜜罐策略（审核意见②，1.0.8 口径更正：蜜罐保持启用）

- HFish 的蜜罐监听端口由 HFish 自身在 `config.toml` 与管理台中配置。1024 以下端口在 Linux 上需要 `CAP_NET_BIND_SERVICE`，旧版本通过 `setcap` 给主二进制授权，导致整个管理台进程长期持有绑定低端口的能力。
- 本版本移除该做法：**不授予、并主动清除**主二进制与 `server` 上的 `cap_net_bind_service`；HFish 一律以非 root 用户 `HFishLite` 运行。策略写入 `${TRIM_PKGVAR}/.lowport_disabled`（1.0.8 起不再声称「蜜罐已关闭」，只声明「未授予提权能力 + 蜜罐状态不变」）：
  ```
  lowport_honeypot=unchanged
  policy=no-setcap-on-main-binary
  honeypot_state=unchanged
  expect=partial-offline-on-ports-below-1024-expected
  ```
- **内置低端口蜜罐保持启用、功能不改动（1.0.8 口径更正）**：`Tomcat`（80）、`TCP`（135）等 HFish 自带蜜罐仍为启用状态。由于进程不是 root、也没有 `CAP_NET_BIND_SERVICE`，绑定 1024 以下端口必然失败，`server.log` 记录 `listen tcp 0.0.0.0:80: bind: permission denied` / `listen tcp 0.0.0.0:135: bind: permission denied`，控制台因此显示**「蜜罐部分离线」——这是预期行为，不是故障**。
- 消除该提示的办法（由用户自行选择，应用不代为改动）：① 在 HFish 管理台关闭 `Tomcat(80)`、`TCP(135)` 这两个蜜罐；② 把这两个蜜罐的监听端口改为 1024 以上（如 `8080`、`1135`）；③ 确有需要在低端口提供服务，由管理员通过端口转发等手段在应用外部实现，风险自负。应用不会为此重新给主二进制授予 `setcap`。
- 卸载时 `${TRIM_PKGVAR}/.lowport_disabled` 与 `.fpk_state` 一并清除，避免残留策略影响再次安装。

### 4.4 进程识别规则（审核隐患④）

- `hfish_pid_matches <pid>`：`readlink -f /proc/<pid>/exe`，realpath 落在 `${TRIM_PKGVAR}/hfish` 之下才认定为本应用的 HFish 进程。
- 该判据同时解决两类历史问题：
  1. **漏判**：通过 `/usr/share/hfish/hfish` 或 `/usr/share/hfish/<版本>/...` 启动的进程，命令行文本与 `${TRIM_PKGVAR}/hfish` 不一致，旧版 `pgrep -f` 匹配不到 → 卸载/重装时 root 进程残留；
  2. **误判**：命令行里出现数据目录路径的其它进程（编辑器、`grep`、`tail`）被当成 HFish，造成“已运行”假象。
- `running_pid` 要求 PID 文件中的进程存活且通过 exe 归属校验，否则回退到 `/proc` 全量扫描；`stop_app`、卸载脚本的 `stop_processes` 均复用同一判据。

### 4.5 路径约定

| 变量 | 值 |
| --- | --- |
| `TRIM_APPDEST` | `/var/apps/HFishLite/target`（app.tgz 解压位置，脚本位于 `target/scripts`） |
| `TRIM_PKGVAR` | `/var/apps/HFishLite/var` |
| HFish 程序与数据 | `${TRIM_PKGVAR}/hfish` |
| HFish 固定数据根 | `/usr/share/hfish`（指向 `${TRIM_PKGVAR}/hfish` 的软链） |
| 管理台端口 | 4433（`config.toml` 中 `web_addr`）；节点端口 4434（`api_addr`，manifest 不声明） |

### 4.6 官方 `install.sh` 误杀规避（1.0.2 修复的核心问题）

- **现象**：在飞牛应用中心手动安装本应用时，进度停在安装阶段，最后提示“执行脚本出错且原因未知”，`TRIM_TEMP_LOGFILE` 与 `info.log` 均无有效错误；低版本系统上另有“该应用仅适用于系统 1.2.1200 及以上版本”的拦截。
- **根因**：HFish 官方 `install.sh` 在启动前会清理已有 HFish 进程，判据是 `ps aux | grep "/hfish" | grep -v grep` 后 `kill -9`（官方客户端脚本 `install_client.sh` 用同一写法，可佐证该风格；部分官方版本按大小写不敏感匹配）。本工程的安装脚本路径为 `/var/apps/HFishLite/target/scripts/hfish_install.sh`，命令行文本含 `/hfish`，**自身命中该判据被 `kill -9`**：进程收到 SIGKILL（退出码 137），EXIT trap 与信号 trap 都不会执行，因此既没有错误输出，也没有任何副作用回收，平台只能显示“原因未知”。
- **1.0.1 的旧做法为何无效**：旧 `guard_self_path` 把自身复制到 `${TRIM_PKGVAR}/.fpkrun/setup_step.sh` 再 `exec`，但该路径仍在 `/var/apps/HFishLite/...` 下，同样不含小写但含 `HFishLite`；更关键的是旧实现在复制或建目录失败时静默 `return 0`，等于没做保护。
- **1.0.2 的做法**：
  1. `hfish_path_has_hfish()` 用大小写不敏感匹配判断当前执行路径是否含 `hfish`（`tr` 转小写后匹配 `*hfish*`）；
  2. 命中时由 `hfish_neutral_dir()` 依次尝试 `${TRIM_PKGTMP}`、`/tmp`、`/var/tmp` 下的 `.fnsetup`（要求目录已存在、可写、路径不含 `hfish`），再以 `mktemp -d /tmp/.fnsetup.XXXXXX` 兜底；
  3. 把 `common.sh` 与执行主体复制到该目录，**副本文件名固定为 `step.sh`**（脚本名同样不能含 `hfish`），`chmod 0755` 后 `export HFISH_SELF_GUARDED=1` 并 `exec bash <中性目录>/step.sh "$@"`，进程号不变、命令行不再含 `hfish`；
  4. 中性目录路径写入 `${TRIM_PKGVAR}/.neutral_run_dir`，由 `hfish_cleanup_hook()` → `hfish_cleanup_neutral_dir()` 在 EXIT trap、信号 trap 中清理（只清理形如 `/*/.fnsetup`、`/*/.fnsetup.*` 且不含 `hfish` 的目录，删除前再次校验，避免误删）；被 SIGKILL 时来不及清理的残留，由卸载脚本 `clean_data` 兜底删除；
  5. 无法建立中性副本时**明确失败**并给出原因（不再静默继续），因为继续必然被官方脚本杀掉。
- 该保护只影响执行路径，不改动安装逻辑、安装包内容与端口；`HFISH_SELF_GUARDED=1` 保证重入后不会再次迁移（防循环）。
- 官方脚本杀进程时仍会终止“命令行含 hfish”的旧 HFish 进程，这一行为被保留（正是重装/升级需要的清理），只是不再波及本应用的安装脚本。

## 5. 安装流程（`install_init` → `install_callback`）

1. **前置检查**（`cmd/install_init`）：root 身份、`TRIM_APPDEST`/`TRIM_PKGVAR` 可写、`uname -m` 属于 `x86_64/aarch64`、必需命令（`tar`、`uname`、`sha256sum`、`curl` 或 `wget`）存在、数据目录可用空间不低于约 400MB、检测是否已有其它 HFish 部署（避免重复安装冲突）、填写了 `wizard_package_path` 时校验本地包存在与体积。
2. **获取安装包**（`hfish_install.sh`）：
   - 架构映射：`x86_64/amd64/x64 → linux-amd64`，`aarch64/arm64 → linux-arm64`；
   - 下载地址：`${wizard_download_base}/hfish-${wizard_hfish_version}-linux-${arch}.tgz`，默认基址 `https://hfish.cn-bj.ufileos.com`，默认版本 `3.3.6`；
   - 若填写 `wizard_package_path`（绝对路径），直接使用本地包，不联网；
   - 1.1.1 起不再提供 `wizard_sha256` 字段：安装包完整性由体积、可解压、目录结构、ELF 架构与官方 HTTPS 通道保证，避免用户填错哈希反而阻断安装；
   - 包体积下限 50MB（官方包约 118MB），并校验包内含 `install.sh`、含唯一顶层目录、`server` 二进制 ELF `e_machine` 与系统架构一致（x86_64=62、aarch64=183）。
3. **执行官方安装命令**：解压到 `${TRIM_PKGVAR}/hfish`，**先**按当前监听策略生成/校准 `config.toml`（默认仅 IPv4），避免官方 `install.sh` 首次拉起时出现 `[::]` 通配监听；然后删除旧顶层 `hfish` 二进制以确保装载本次版本，在数据目录内执行 `bash ./install.sh`。
4. **回收官方脚本副作用**：
   - 官方 `install.sh` 会 `ps aux | grep "/hfish" | kill -9`，脚本自身路径含 `hfish` 会命中该特征被 SIGKILL，因此先用 `guard_self_path` 把自身与 `common.sh` 复制到不含 `hfish` 字样的中性临时目录（`${TRIM_PKGTMP}`/`/tmp`/`/var/tmp` 下的 `.fnsetup`，副本名 `step.sh`）后 `exec bash` 重入，退出时自动清理（详见 4.6）；
   - 按 `/proc/<pid>/exe` realpath 判定找到官方脚本启动的 root 进程并终止（改由应用中心以 `HFishLite` 身份启停）；若仍有 root 进程无法回收，安装直接失败，不留 root 常驻；
   - 删除 crontab 中指向 `${TRIM_PKGVAR}/hfish` 的每分钟守护项；
   - 仅当安装前 `/etc/profile` 中不存在 `unset MAILCHECK` 时，撤销该追加行（先备份到 `${TRIM_PKGVAR}/.etc_profile.bak`）。
5. **收尾**：数据目录递归 `chown` 给 `HFishLite:HFishLite`（脚本与二进制不可写）、清除 `hfish`/`server` 等文件上的历史文件能力并写入低端口禁用策略、建立/校准 `/usr/share/hfish` 软链、再次按策略校准 `config.toml`、写 `.fpk_state`（版本/架构/ipv6/bind_addr/lowport）。
6. **幂等**：目标版本已安装（`.fpk_state` 记录的版本与架构一致且二进制存在）时，安装脚本直接跳过重复安装。

升级（`cmd/upgrade_callback`）复用同一安装脚本并带 `--force`：先备份旧程序文件，失败则回滚并尝试重启旧服务；`config.toml`、数据库、日志等数据在升级中保留。

## 6. 桌面入口（功能 ②）

`app/ui/config`：

```json
{
  ".url": {
    "HFishLite.main": {
      "title": "HFish 蜜罐",
      "icon": "images/icon_{0}.png",
      "type": "url",
      "protocol": "https",
      "port": "4433",
      "url": "/web/",
      "allUsers": false
    }
  }
}
```

- `port="4433"` 与 `manifest` 的 `service_port` 一致（本版本只声明 4433 单端口），静态校验脚本已做一致性检查。
- `allUsers=false`：仅管理员可见。
- 管理台为自签名 HTTPS，浏览器首次访问需手动信任证书；建议通过“桌面图标 → 打开链接”访问，避免手工输入地址。
- 默认账号 `admin`、默认口令 `HFish2021`，首次登录后必须修改（安装向导与安装完成提示均已说明）。

## 7. 卸载流程（功能 ③）

`cmd/uninstall_init`（移除应用文件前执行）：

1. `hfish_uninstall.sh` 停止 HFish 进程（按 `/proc/<pid>/exe` realpath 判定归属，覆盖 `/usr/share/hfish` 软链路径与 root 残留，PID 文件仅作兜底且同样校验 exe 归属）；
2. 清理 crontab 中指向数据目录的守护项；
3. 若 `/etc/profile` 中 `unset MAILCHECK` 为官方安装追加行则撤销；
4. 解除或清理 `/usr/share/hfish`（软链/挂载点），避免遗留；
5. 依据 `wizard_purge_data`：为真时删除 `${TRIM_PKGVAR}/hfish`、`.fpkrun`、`.neutral_run_dir`（及其中性运行目录残留）、`.etc_profile.new` 等；否则保留数据与配置。

`cmd/uninstall_callback`：自包含清理 `/usr/share/hfish` 残留（脚本已删时仍可执行）。任何收尾异常只记录告警，**不阻断卸载**，保证用户能完成卸载。

## 8. 向导字段与环境变量

| 向导文件 | 字段 | 类型 | 默认值 | 作用 |
| --- | --- | --- | --- | --- |
| `wizard/install` | `wizard_hfish_version` | text | `3.3.6` | 目标 HFish 版本，正则限制 `x.y.z`；**1.0.10 起字段后附 tips**：用于拼接包名与下载地址、默认值为已验证版本、填成官方不存在版本的后果 |
| | `wizard_download_base` | text | `https://hfish.cn-bj.ufileos.com` | 官方分发地址前缀；**附 tips**：拼接规则、必填与格式要求、不可达时的多源回退链与日志位置 |
| | `wizard_package_path` | text | 空 | 本地官方安装包绝对路径，填写后不联网；**附 tips**：留空含义、必须绝对路径且禁止 `../`、缺失/校验不过时回退联网、架构匹配要求 |
| | （1.1.1 已删除）`wizard_sha256` | — | — | 原「安装包 SHA256」字段与说明整体移除，后端 `verify_sha256` 与两份 `common.sh` 的日志依赖同步删除 |
| `wizard/upgrade` | `wizard_hfish_version` / `wizard_package_path` | text | 同上 | 升级时重新获取并覆盖程序文件；**两个字段各附简短 tips**（含回退低版本的兼容性提示），1.1.1 起无 `wizard_sha256` |
| `wizard/uninstall` | `wizard_purge_data` | checkbox | `"false"` | 卸载时是否删除数据与配置；勾选框与标签同行，选项 `{label:"确定一并删除", value:"true"}` |
| `wizard/install` 第 3 步 | `wizard_enable_ipv6` | checkbox | `"关闭"` | 安装时是否启用 IPv6 监听；勾选框与标签同行，选项 `{label:"开启", value:"开启"}` |
| `wizard/config` | `wizard_enable_ipv6` | checkbox | `"关闭"` | 应用设置是否启用 IPv6 监听；选项 `{label:"开启", value:"开启"}`，只读态只显示当前状态一个标签 |
| | （1.1.9 已删除）`wizard_bind_addr` | — | — | 监听地址固定为「自动（全部网卡）」，安装向导与应用设置均不再展示该字段 |
| | （1.1.9 已删除）`wizard_bind_custom` | — | — | 同上，手填入口一并移除；脚本侧仍保留 `auto` 兜底与校验逻辑 |
| | tips | tips | — | 2 条：①勾选「开启」为双栈、不勾选（关闭，默认）仅 IPv4，附防火墙与访问控制前置确认；②4433 由本应用声明并检测、4434 由 HFish 自身监听需自行放行、非 root 无法绑定 1024 以下端口故低端口蜜罐显示「部分离线」属预期。监听地址相关说明已从本页移除 |

说明：1.0.10 起 `wizard/install` 与 `wizard/upgrade` 的每个参数字段后都紧跟一条 `tips`，`wizard/config` 保留 3 条引导；`tips` 项按飞牛向导规范只使用 `type` + `helpText`（不带 `field`/`initValue`），否则 `fnpack build` 会报向导内容校验失败。**1.2.0 起**：`checkbox` 的 `initValue` 必须是字符串（不可传数组 `[]`，否则 `fnpack build` 拒绝），且必须带非空 `options`（每项含 `label` 与 `value`）；本工程 IPv6 与卸载删除两处勾选框取值分别为「关闭 / 开启」与 `false / true`，脚本按 `hfish_wizard_flag_true` 同时识别中文与英文真值。`wizard` 无布局 / 对齐 / 条件显隐字段，勾选框与标签是否同行、只读态显示几个标签均由客户端渲染决定，需真机确认。

### 8.1 1.1.1 规范核实结论：文件浏览选择与条件显示（依据 event_id 44 官方文档与本地留档）

| 需求 | 官方规范是否支持 | 依据 | 最接近的可行实现 |
| --- | --- | --- | --- |
| 安装路径「浏览选择」文件/目录（覆盖 NAS 与手机/电脑上传的文件） | **不支持** | 官方 `wizard` 字段类型只有 `text` / `password` / `radio` / `checkbox` / `select` / `switch` / `tips`，字段属性只有 `stepTitle` / `items` / `field` / `type` / `label` / `initValue` / `options` / `rules` / `helpText`，`rules` 仅 `required` / min-max / `len` / `pattern`；全文无 `file` / `dir` / `path` / `browse` / `upload` 之类控件。`manifest.disable_authorization_path` 只是应用设置页的授权目录显示开关，不是安装向导的文件选择项 | 保持 `text` 输入框并在 `tips` 说明「先用文件管理上传到 NAS（手机/电脑可经网页或共享上传），再粘贴绝对路径」；`hfish_install.sh` 的 `resolve_local_package()` 容错首尾空格、外层引号、`file://` 前缀与 `~/`，填成目录时按版本与架构自动取名，路径无效或文件缺失则回退联网下载 |
| 「手动填写网卡地址」按 `wizard_bind_addr` 取值条件显示/隐藏 | **不支持** | 同一份字段规范没有 `dependsOn` / `showWhen` / `visibleWhen` / `hidden` / `disabled` 等联动属性，控件无法依据其它字段取值渲染（`hfish_inject_bind_options` 也只能改写 `options` 静态候选） | 字段常驻显示，`label` 与 `tips` 明写「仅在选择『手动填写网卡地址...』时生效」；`hfish_opt_bind` 在非 `custom` 取值时忽略手填内容并记日志，`config_callback` 命中不在本机的地址时回退「自动」并清空手填，行为与提示保持一致 |
| 网卡下拉动态枚举 | **不支持**（页面加载时无法枚举网卡） | 同上，`select.options` 只是静态列表 | 沿用 1.0.9 方案：安装 / 升级 / 保存 / 启动时由 `hfish_write_bind_options` 把本机 IPv4（带网卡名）写入运行时副本 |

> 结论：1.1.1 的三项改造中，「删除 SHA256 字段」「安装时提供网络监听设置」可完全按规范实现；「浏览选择」与「真正的条件隐藏」官方规范不支持，已按上表给出最接近的可行实现，界面效果图不绘制不存在的浏览按钮与隐藏效果。


## 9. 与项目知识库的核对结论（飞牛fnOS开发者文档 event_id 44、飞牛审核要求 event_id 46、HFish部署 event_id 45）

- **生命周期脚本运行身份**：由 `config/privilege` 的 `run-as` 声明决定，本工程为 `root`；卸载回调与安装回调均自行校验 root。
- **桌面图标链接字段**：`app/ui/config` 的 `.url` 下按 `desktop_applaunchname` 定义入口，`type="url"` 时由 `protocol` + `port` + `url` 组合成链接，图标用 `images/icon_{0}.png` 占位符取 64/256。
- **多端口**：`service_port` 支持逗号分隔多端口，需 `os_min_version >= 1.2.1200`，`checkport=true` 时任一端口占用即阻止启动。**本工程 1.0.2 起改为单端口 4433 + `os_min_version=0.0.1`**，以兼容 1.2.1200 以下系统（与 `hfish-all` 一致），4434 由 HFish 自身监听、不由 manifest 声明与检测。
- **向导**：字段名即环境变量名，自定义字段使用 `wizard_` 前缀，禁止使用保留前缀 `TRIM_`；`tips` 仅 `type` + `helpText`。
- **审核对 root / 特权 / IPv6 的要求**：知识库 event_id 46 的 L5 条目（源自应用中心本次审核反馈）已明确：①管理台、数据 API 与蜜罐端口不得由同一 root 进程统一监听，应降为应用专属低权限用户；②低端口蜜罐的特权操作不得由主二进制承担（不得靠 `setcap` 让主进程长期持有 `CAP_NET_BIND_SERVICE`），需拆分最小权限 helper 或默认不启用并说明；③不得默认暴露公网 IPv6 监听，向导必须提供有效控制项；④闭源 stripped 二进制不构成免责理由；⑤对 `/proc` 进程归属判定不能只看命令行文本。仍未检索到“允许/禁止安装阶段联网下载并执行官方脚本”的专门条款。

## 10. 审核关注点与本工程的处置

| 关注点 | 本版本状态 | 处置与说明 |
| --- | --- | --- |
| 管理台/API 由 root 长驻 | **已整改**：常驻业务进程一律 `HFishLite`（非 root），root 仅一次性安装/卸载集成 | `runuser` 降权启动、启动前回收 root 残留、拒绝 UID 0 用户、删除 `nobody` 回退、`status` 检出 root 即报未就绪（详见 4.1） |
| 低端口蜜罐特权由主二进制承担 / `setcap` 提权 | **已整改**：移除全部 `setcap +ep`，并 `setcap -r` 清除历史能力；低端口蜜罐默认不启用 | 策略落盘 `${TRIM_PKGVAR}/.lowport_disabled`；确有需要由管理员用外部端口转发等方案，风险自负（详见 4.3） |
| 默认暴露公网 IPv6 监听 | **已整改**：默认关闭 IPv6，不写 `[::]` 通配；关闭时 `web_addr` / `api_addr` 为 IPv4 通配，勾选「开启」后才写 Go 双栈写法（host 留空 `:4433` / `:4434`） | 安装向导与应用设置均以勾选框 `wizard_enable_ipv6` 提供有效控制项（默认「关闭」），选择持久化到 `config.toml`；监听地址固定「自动（全部网卡）」，不提供手填入口（详见 4.2） |
| 进程识别漏洞导致 root 残留 / 假“已运行” | **已整改**：按 `/proc/<pid>/exe` realpath 判定，覆盖 `/usr/share/hfish` 软链 | 生命周期与卸载脚本共用同一判据，PID 文件须通过 exe 校验（详见 4.4） |
| `config/privilege` 仍为 `run-as: root` | **保留（折中，遗留风险）** | 飞牛规范建议长期服务使用 `run-as=package`；但 HFish 官方 `install.sh` 硬编码 `/usr/share/hfish`，需 root 才能在包用户无权限的系统路径下创建并写入、写 `/etc/profile` 与 crontab，改为 `package` 会导致安装失败。故 root 仅保留为“一次性系统集成”身份，业务进程已降权到 `HFishLite`。若审核仍不接受，需改为随包分发官方 tgz 并放弃官方 `install.sh`（自研部署），工作量较大 |
| 管理台/API 与蜜罐端口仍为同一进程 | **部分整改（遗留风险）** | 三者已不再是 root，但仍是同一个 `HFishLite` 进程监听。闭源二进制无法拆分 HFish 内部线程结构，真正的“最小权限 helper”需 HFish 上游改造；本版本用“低端口默认不启用 + 移除 setcap”把高风险面收到 1024 以上端口 |
| 安装阶段联网下载并执行官方脚本 | 保留（向导可完全离线） | `wizard_package_path` 填本地包即不联网；下载或本地包均做体积、结构、ELF 架构二次校验（1.1.1 起不再做哈希校验） |
| 修改 `/etc/profile`、crontab | 官方 `install.sh` 写入，应用负责回收 | 安装后删除指向本应用数据目录的 crontab 行；仅当安装前不存在 `unset MAILCHECK` 时才撤销该行（带备份）；卸载时再次回收 |
| 数据目录与共享目录 | 不使用共享目录（`config/resource` 为空） | HFish 数据仅位于 `${TRIM_PKGVAR}/hfish`，通过 `/usr/share/hfish` 软链访问，不写入其它 NAS 数据 |

## 11. 静态校验结果

### 11.0 1.2.2（最新口径）

| 项目 | 命令 / 方式 | 结果 |
| --- | --- | --- |
| 向导结构自检 | `python tools/check_wizard.py` | 6 项通过、0 警告、0 失败：`install` 3 步 / 4 字段、`config` 1 步 / 1 字段、`uninstall` 1 步 / 1 字段、`upgrade` 2 步 / 2 字段、`manifest version=1.2.2` 与 `changelog` 一致、`desktop_uidir=ui` 存在 |
| Shell 语法 | `bash -n app/scripts/common.sh`、`bash -n cmd/_shared/common.sh` | 均返回 0（通过） |
| 包内校验 | `META-INF/checksums.json` 逐文件 | 20/20 一致 |
| `manifest.checksum` | 与包内 `app.tgz` 的 MD5 对比 | 一致 |
| 签名 | `META-INF/signature.json` | `RSA-SHA256`，含 `developer.crt`（`CN=fnOS Development: dev_aecd7fd6fb (2135577404), OU=P1, O=fnOS`） |

> 以上为 1.2.0 的校验方式与源码侧结果；文案或包内容再次改动后，需按同一套命令复跑并同步更新本节。

### 11.1 历史：1.0.7 文案精简后

| 项目 | 命令/方式 | 结果 |
| --- | --- | --- |
| Shell 语法 | Git Bash `bash -n` 逐个检查 `cmd/*`（9 个）、`cmd/_shared/common.sh`（1 个）、`app/scripts/*.sh`（3 个） | **13/13 `SYNTAX OK`，fail=0** |
| 1.0.7 文案与未改动项校验 | `temp/validate_cfg_1_0_7.py`（在 1.0.6 校验脚本基础上改为断言两处 `label` 已精简为纯标题、其余项不变） | **PASS=144，FAIL=0**：两处 `label` 精确等于「启用 IPv6 监听」「监听地址」且无任何括号字符、无「默认关闭/建议仅在受控内网开启/全部网卡/限定网卡」等残留；`field`/`type`/`initValue` 不变；正则 11 组取值判定与 1.0.6 完全一致；两条 `tips` 与 `rules.message` 原文保留；`cmd/_shared/common.sh` 与 `app/scripts/common.sh` 仍逐字节一致；文本文件无 BOM / 无 CRLF |
| 1.0.7 包内一致性 | `temp/verify_fpk_107.py`（解包逐字节比对 + `checksums.json` 全量复核 + 与 1.0.6 包差异对比 + 签名结构核对） | **PASS=58，FAIL=0**（详见下方"1.0.7 构建产物信息"） |
| 1.0.6 IPv6 行为仿真（历史记录） | `temp/sim_106.sh`（POSIX Bash 沙箱，复刻设备现场：`bindv6only=1`、`/proc/net/if_inet6` 存在/缺失两种内核） | **PASS=50，FAIL=0**：开启 IPv6 生成 `":4433"`/`":4434"`、关闭 IPv6 生成 `0.0.0.0:4433`、指定 IPv4 精确监听、`:::4433`/`[::]:4433`/带端口/裸 IPv6/越界端口全部拒绝、旧配置（`:::4433`）在 `config_callback` 与 `preflight` 均被识别并拒写/拒启、期望协议族按开关与系统支持变化、协议族判定可区分「仅 IPv4」「仅 IPv6」「双栈」 |
| 配置与结构校验（1.0.6 记录） | `temp/validate_cfg_1_0_6.py` | **PASS=129，FAIL=0**（文本文件 22 个，无 BOM / 无 CRLF）；含 1.0.6 新增函数落位、`:::${PORT}` 写法在生成/校验/写盘三处被拦截、默认仍为 `0.0.0.0`、`hfish_expect_families` 按 `hfish_ipv6_support` 收敛（内核无 IPv6 时不要求 IPv6 就绪）、`cmd/_shared/common.sh` 与 `app/scripts/common.sh` 逐字节一致 |
| 包内一致性（1.0.6 记录） | `temp/verify_fpk_106.py` | 见下方"1.0.6 构建产物信息（历史）" |
| JSON 配置 | 解析 `config/privilege`、`config/resource`、`app/ui/config` | 3/3 `JSON_OK`，`run-as=root`、`username/groupname=HFishLite` |
| 向导 | 解析 4 个 `wizard/*` | 4/4 `WIZARD_OK`（install 2 步 5 项、upgrade 2 步 4 项、uninstall 1 步 2 项、config 1 步 4 项） |
| manifest | 按飞牛 `key=value` 线性格式解析 | `MANIFEST_OK`，字段 17 个，`version=1.0.7`、`os_min_version=0.0.1`、`service_port=4433`、`checkport=true` |
| 编码 | 全部文本文件（22 个）BOM / CRLF 检查 | 无 BOM、全部 LF |

1.0.7 构建产物信息（已实际构建核对）：

- 文件：`C:\Users\54564\fpkbuild\hfish-lite\HFishLite1.0.7.fpk`
- 大小 / SHA256：`114,767` 字节 / `9D62E3A6F25EAFFFA34769C9463F3090DD603AC18D50E8CD103EEF8699CE473B`（重新构建会因包内时间戳变化导致 SHA256 不同，发布以实际包为准）
- 包内一致性：`temp/verify_fpk_107.py` **PASS=58，FAIL=0** —— 23 个包内文件、`checksums.json` 20/20 逐字节匹配、包内 `manifest version=1.0.7` 且与工程源 `manifest` 字段值一致（仅 `fnpack` 追加的 `checksum` 与排版差异）、`changelog` 以 1.0.7 开头并保留 1.0.6/1.0.5/1.0.0 段
- 包内文案核验：`wizard/config` 与工程源完全一致，`wizard_enable_ipv6.label` = `启用 IPv6 监听`、`wizard_bind_addr.label` = `监听地址`，两者不含任何括号字符；与 `HFishLite_1.0.6_prev.fpk` 内 `wizard/config` 逐字段对比，**差异仅这两个 `label`**；`wizard/config` 仍为 1 步 4 项、2 条 `tips`、开关默认 `false`、地址默认空
- 未改动项核验：除 `manifest`、`META-INF/checksums.json`、`META-INF/signature.json`、`wizard/config` 外，包内其余文件与 1.0.6 包逐字节一致；`app.tgz` 内 `scripts/common.sh`、`scripts/hfish_install.sh` 与工程一致，`cmd/_shared/common.sh` 与 `app/scripts/common.sh` 逐字节一致；`cmd/config_callback` 仍解析 `wizard_enable_ipv6`、校验并写回 `wizard_bind_addr`；`cmd/main` 仍含 `preflight` 与 `hfish_expect_families`；无代码级 `:::` 拼接
- 签名：`META-INF/signature.json`（`algorithm=RSA-SHA256`），证书 DER SHA256 指纹 `D7:C2:14:F2:E6:E0:B5:CE:3A:2F:19:73:53:4E:D3:47:38:82:91:F7:CE:2F:DD:A0:10:02:DD:42:4E:C1:08:D9`（与 1.0.6 同证书），签名值 256 字节（RSA-2048）
- 回滚包：已归档 `HFishLite_1.0.6_prev.fpk`（原 `HFishLite1.0.6.fpk` 副本），`HFishLite_1.0.0_prev.fpk` ~ `HFishLite_1.0.6_prev.fpk` 全部在工程目录
- 说明：`fnpack` 会用固定排版（对齐空格 + CRLF）重写包内 `manifest`，属工具行为；工程内源 `manifest` 仍为 LF。

1.0.6 构建产物信息（历史，已实际构建核对）：

- 文件：`C:\Users\54564\fpkbuild\hfish-lite\HFishLite1.0.6.fpk`
- 大小 / SHA256：`114,564` 字节 / `04C31230DDB3D8EC7794F6F5092FC2EA802FEF18D0BA4A1A09B69551E3B7F566`（重新构建会因包内时间戳变化导致 SHA256 不同，发布以实际包为准）
- 包内一致性：`temp/verify_fpk_106.py` **PASS=91，FAIL=0** —— 23 个包内文件、`checksums.json` 20/20 逐字节匹配、`app.tgz` 内 `scripts/common.sh` 与 `scripts/hfish_install.sh` 与工程一致、`cmd/_shared/common.sh` 与 `app/scripts/common.sh` 逐字节一致、包内 `manifest version=1.0.6` 且 changelog 保留 1.0.5/1.0.4 段、无 BOM、无遗留 `HFishLite.fpk`、无代码级 `:::` 拼接与硬编码 `hfish/3.3.x` 路径（仅注释与告警文案引用历史错误写法）
- 包内 1.0.6 修复点核验：`hfish_validate_bind` / `hfish_opt_bind` / `hfish_listen_addr` / `hfish_set_toml_addr` / `hfish_apply_listen_config` / `hfish_validate_listen_addr` / `hfish_expect_families` / `hfish_listen_families` / `hfish_bindv6only` / `hfish_dump_listen_diag` / `hfish_ipv6_support` / `hfish_read_toml_addr` 均入包，`cmd/main` 的 `preflight` 校验与 `preflight` 诊断落盘、`listen-family` 就绪判定、失败文案含 `bindv6only` 与 `web_addr`/`api_addr` 均存在，`cmd/config_callback` 解析 `wizard_enable_ipv6`、校验 `wizard_bind_addr` 并写回两个监听地址
- 签名：`META-INF/signature.json`（`algorithm=RSA-SHA256`），证书 DER SHA256 指纹 `D7:C2:14:F2:E6:E0:B5:CE:3A:2F:19:73:53:4E:D3:47:38:82:91:F7:CE:2F:DD:A0:10:02:DD:42:4E:C1:08:D9`，签名值 256 字节（RSA-2048），与 1.0.5 同证书同算法同长度
- 保留的回滚包（1.0.0 ~ 1.0.5 全部在工程目录）：
  - `HFishLite_1.0.0_prev.fpk`：57,048 字节 / `9A17952BAEC97F4B05AD711CDB677227CEFD8852F15E09CACD1AC09038FE2681`
  - `HFishLite_1.0.1_prev.fpk`：62,327 字节 / `50E7E394F42DC8DDD392CC85FC2AAB8850F7DEA6441F9836D53E33D001F4B4A9`
  - `HFishLite_1.0.2_prev.fpk`：77,191 字节 / `8CF626EF876F6761B9D8A65B3E2D681C30F6F98CA7A33E9FE966FF2A2BD695E5`
  - `HFishLite_1.0.3_prev.fpk`：77,531 字节 / `BD6A2462615015AAECB900C5819A318E8E0124C5827292F3B671D34C86871671`
  - `HFishLite_1.0.4_prev.fpk`：88,021 字节 / `B53B29F14EDF8E8B89140C04CEC0E41CAC56C474F908B606B7A933C4EBA0BE33`
  - `HFishLite_1.0.5_prev.fpk`：101,824 字节 / `D46CB2EF1BE4A481CC73682934E810B870596A04D0740BCBAB1452E853E0CB38`
- 说明：`fnpack` 会用固定排版（对齐空格 + CRLF）重写包内 `manifest`，属工具行为；工程内源 `manifest` 仍为 LF。

### 11.1 1.0.5 校验记录（历史）

| 项目 | 命令/方式 | 结果 |
| --- | --- | --- |
| Shell 语法 | Git Bash `bash -n` 逐个检查 `cmd/*`（9 个）、`cmd/_shared/common.sh`（1 个）、`app/scripts/*.sh`（3 个） | **13/13 `SYNTAX OK`，fail=0** |
| 1.0.5 故障复刻仿真 | `temp/sim_105_v2.sh`（POSIX Bash 沙箱，复刻设备现场：`version` 标记 `3.3.7`、`config.toml` `default.version=3.3.7`、`server-3.3.7.tgz`、陈旧锁、顶层旧二进制） | **PASS=47，FAIL=0** |
| 配置与结构校验（1.0.5） | `temp/validate_cfg_1_0_5.py` | **PASS=111，FAIL=0**（文本文件 22 个） |
| 包内一致性（1.0.5） | `temp/verify_fpk_105.py` | 见 1.0.5 构建产物信息（88,021 字节之后的 1.0.5 包） |
| manifest（1.0.5） | 按飞牛 `key=value` 线性格式解析 | `MANIFEST_OK`，`version=1.0.5` |

### 11.2 1.0.4 校验记录（历史）
| 项目 | 命令/方式 | 结果 |
| --- | --- | --- |
| Shell 语法 | Git Bash `bash -n` 逐个检查 `cmd/*`（9 个）、`cmd/_shared/common.sh`（1 个）、`app/scripts/*.sh`（3 个） | **13/13 `SYNTAX OK`，fail=0** |
| 1.0.5 故障复刻仿真 | `temp/sim_105_v2.sh`（POSIX Bash 沙箱，复刻设备现场：`version` 标记 `3.3.7`、`config.toml` `default.version=3.3.7`、`server-3.3.7.tgz`、陈旧锁、顶层旧二进制） | **PASS=47，FAIL=0**；覆盖 T0 现场快照、T1 版本状态对齐（标记/`config.toml` 修回 `3.3.6`、保留 `date`/`desc`/其它段、孤儿包隔离、正常包保留、锁清理）、T2 幂等、T3 顶层二进制同步（替换、二次同步不重复复制、版本目录缺二进制/不存在/空参数返回 1）、T4 部署不完整拒绝启动、T5 仅统计本次启动新增的 `not found version dir[...]` 行、T6 `fpk-main.log` 尾部落盘 `install-debug.log`、T7 `/usr/share/hfish` 实体残留隔离 |
| 配置与结构校验 | `temp/validate_cfg_1_0_5.py` | **PASS=111，FAIL=0**（文本文件 22 个）；含 1.0.5 新增 17 个公共函数落位、安装/卸载/启动三处调用点、`verify_manager_binary` 拒绝系统路径、失败诊断字段、无硬编码 `hfish/3.3.x` 版本目录路径 |
| 包内一致性 | `temp/verify_fpk_105.py`（解包逐字节比对 + `checksums.json` 全量复核 + 签名结构核对） | 见下方"1.0.5 构建产物信息" |
| JSON 配置 | 解析 `config/privilege`、`config/resource`、`app/ui/config` | 3/3 `JSON_OK`，`run-as=root`、`username/groupname=HFishLite` |
| 向导 | 解析 4 个 `wizard/*` | 4/4 `WIZARD_OK`（install 2 步 5 项、upgrade 2 步 4 项、uninstall 1 步 2 项、config 1 步 4 项） |
| manifest | 按飞牛 `key=value` 线性格式解析 | `MANIFEST_OK`，字段 17 个，`version=1.0.5`、`os_min_version=0.0.1`、`service_port=4433`、`checkport=true` |
| 编码 | 全部文本文件（22 个）BOM / CRLF 检查 | 无 BOM、全部 LF |

| 项目 | 命令/方式 | 结果 |
| --- | --- | --- |
| Shell 语法 | Git Bash `bash -n` 逐个检查 `cmd/*`（9 个）、`cmd/_shared/common.sh`（1 个）、`app/scripts/*.sh`（3 个） | **13/13 `BASH_OK`，fail=0** |
| acquire_package 分支仿真 | `temp/t104c.sh`（独立沙箱目录，每场景重置 `TRIM_PKGVAR`/缓存/假 curl/wget）覆盖 16 个场景：无 curl 无 wget、仅 wget、DNS 失败、TLS 证书失败、HTTP 404、HTTP 200 但空文件、体积不足、sha256 不匹配、非 tgz、缺 `install.sh`、ELF `e_machine` 不符、缓存目录不可写、磁盘不足、单次超时、curl 失败→wget 成功、主源失败→备用源成功、离线包可用、离线包不可用后回退联网 | **PASS=16，FAIL=0**（每个场景都校验退出码 1 + 原因分类标签命中 + 诊断字段齐全） |
| 配置与结构校验（1.0.4） | `temp/validate_cfg_1_0_4.py` | **PASS=71，FAIL=0**（文本文件 22 个）；含 17 类原因分类逐类落位、curl→wget 与多源回退、`wizard_package_path` 兜底、日志位置与诊断字段、`cmd/_shared/common.sh` 与 `app/scripts/common.sh` 逐字节一致 |
| 包内一致性 | `temp/verify_fpk_104.py`（解包逐字节比对 + `checksums.json` 全量复核 + 签名结构核对） | **PASS=58，FAIL=0**；`checksums.json` 20/20 匹配、`app.tgz` 与工程一致、`cmd/_shared/common.sh` 字节一致、包内 `manifest version=1.0.4` |
| JSON 配置 | 解析 `config/privilege`、`config/resource`、`app/ui/config` | 3/3 `JSON_OK`，`run-as=root`、`username/groupname=HFishLite` |
| 向导 | 解析 4 个 `wizard/*` | 4/4 `WIZARD_OK`（install 2 步 5 项、upgrade 2 步 4 项、uninstall 1 步 2 项、config 1 步 4 项） |
| manifest | 按飞牛 `key=value` 线性格式解析 | `MANIFEST_OK`，字段 17 个，`version=1.0.4`、`os_min_version=0.0.1`、`service_port=4433`、`checkport=true` |
| 编码 | 全部文本文件（22 个）BOM / CRLF 检查 | 无 BOM、全部 LF |
| 打包与签名 | `fnpack build`（fnpack 1.3.4） | **打包成功**，重命名为 `HFishLite1.0.4.fpk`，88,021 字节 |

构建产物信息：

- 文件：`C:\Users\54564\fpkbuild\hfish-lite\HFishLite1.0.4.fpk`
- 大小 / SHA256：`88,021` 字节 / `B53B29F14EDF8E8B89140C04CEC0E41CAC56C474F908B606B7A933C4EBA0BE33`（重新构建会因包内时间戳变化导致 SHA256 不同，发布以实际包为准）
- 保留的回滚包：`HFishLite_1.0.0_prev.fpk`（57,048 字节 / `9A17952BAEC97F4B05AD711CDB677227CEFD8852F15E09CACD1AC09038FE2681`）、`HFishLite_1.0.1_prev.fpk`（62,327 字节 / `50E7E394F42DC8DDD392CC85FC2AAB8850F7DEA6441F9836D53E33D001F4B4A9`）、`HFishLite_1.0.2_prev.fpk`（77,191 字节 / `8CF626EF876F6761B9D8A65B3E2D681C30F6F98CA7A33E9FE966FF2A2BD695E5`）、`HFishLite_1.0.3_prev.fpk`（77,531 字节 / `BD6A2462615015AAECB900C5819A318E8E0124C5827292F3B671D34C86871671`）
- 签名：`META-INF/signature.json`（`algorithm=RSA-SHA256`、`version=1`），证书 DER SHA256 指纹 `D7:C2:14:F2:E6:E0:B5:CE:3A:2F:19:73:53:4E:D3:47:38:82:91:F7:CE:2F:DD:A0:10:02:DD:42:4E:C1:08:D9`，与 `signature.json.certificate_sha256` 一致，签名值 256 字节（RSA-2048），与已交付的 1.0.3 包同证书同算法
- 包结构：`app.tgz`、`cmd/`（9 个脚本 + `_shared/common.sh`）、`config/privilege`、`config/resource`、`ICON.PNG`、`ICON_256.PNG`、`manifest`、`wizard/`（4 个）、`META-INF/`（`developer.crt`、`signature.json`、`checksums.json`）

说明：`fnpack` 会把包内 `manifest` 重写为对齐空格 + CRLF 的固定排版并补写 `checksum` 字段，这属工具行为，不是本工程的编码问题（工程内源文件仍为 LF）。
说明：`fnpack` 未公开 `signature.json` 的签名原文（对 `checksums.json`、`manifest`、摘要串等多种候选内容用证书公钥均无法验签，1.0.3 已交付包表现相同），因此签名按"算法一致 + 证书指纹一致 + 签名块长度一致 + `checksums.json` 20/20 自校验通过"核对。

## 12. 本地无法验证、需真机确认的点

1. **HFish 官方包下载可达性**：设备能否访问 `https://hfish.cn-bj.ufileos.com`，以及 `hfish-3.3.6-linux-amd64.tgz` / `-linux-arm64.tgz` 的实际文件名与体积是否与脚本约定（`hfish-<版本>-linux-<架构>.tgz`，≥50MB）一致。
2. **官方 `install.sh` 真实副作用范围**：脚本按 `unset MAILCHECK`、crontab 指向 `${TRIM_PKGVAR}/hfish`、`ps aux | grep "/hfish"` 三种特征做回收，需真机确认新版本安装脚本是否新增其它系统改动（如 systemd 单元、`/etc/rc.local`）。
3. **`guard_self_path` 中性路径自保护有效性**：真机安装时，进程命令行应为 `/tmp/.fnsetup/step.sh`（或 `${TRIM_PKGTMP}/.fnsetup/step.sh`）等不含 hfish 字样的路径，官方 `install.sh` 的 `ps aux | grep "/hfish" | kill -9` 不应命中安装脚本本身；安装结束（成功/失败/被停）后中性目录与 `${TRIM_PKGVAR}/.neutral_run_dir` 应被清理，`/tmp/.fnsetup*` 无残留（Windows Git Bash 的 `/tmp` 删除映射异常，此项只能在 Linux 真机确认）。
4. **低端口蜜罐在不提权下的行为**：默认不给任何文件能力，需确认在管理台启用 22/80 等低端口蜜罐时 HFish 仅报绑定失败（或拒绝保存），不崩溃、不退出，4433/4434 仍正常；`getcap /var/apps/HFishLite/var/hfish/hfish` 与 `…/<版本>/server` 应无输出。
5. **非 root 降权启动**：`runuser`/`su` 在飞牛上是否可用，`HFishLite` 用户对 `${TRIM_PKGVAR}/hfish` 的读写权限是否满足 HFish 运行（含 `database`、`logs`、`report`、`*.pem` 写入）。
6. **桌面入口链接替换**：`app/ui/config` 中 `port="4433"`、`{0}` 图标占位符与 `protocol="https"` 组合是否被桌面正确解析为 `https://<NAS地址>:4433/web/`；自签名证书在桌面内嵌浏览器中的表现。
7. **`ctl_stop=true` 与卸载顺序**：应用中心停服是否调用 `cmd/main stop` 后再执行 `uninstall_init`，卸载时 HFish 进程是否已停止（脚本本身也会再停一次，需确认无重复冲突）。
8. **`switch` 向导初值类型**：`wizard/uninstall` 的 `initValue` 使用字符串 `"false"`（JSON 布尔形式曾被 `fnpack` 拒绝），需真机确认应用中心能正确渲染默认关闭，且提交值为 `false` 字符串。
9. **单端口 `checkport` 与 4434 自行放行**：`service_port=4433` 时 4433 被占用应阻止启动并给出提示；4434 不在 manifest 声明范围，需用户自行在系统防火墙放行，且低版本系统不会检测 4434 占用（安装前需自行确认其空闲）。
10. **升级路径**：`cmd/upgrade_callback` 的备份/回滚在真机上是否保留 `config.toml`、`database`、`logs`，以及升级后是否需手动再信任证书。
11. **包内脚本执行位**：`cmd/*` 在包内为 `0666`，需确认飞牛调用时自行 `chmod` 或直接以解释器执行。
12. **审核结论**：`run-as=root`（仅一次性集成）配合业务进程降权是否被审核接受；若被要求必须 `run-as=package`，需改为把 HFish 官方 tgz 随包分发（约 118MB/架构）并自研部署，放弃官方 `install.sh`。
13. **IPv6 默认关闭的实测**：安装完成后 `ss -ltnp | grep -E '4433|4434'` 应只出现 `0.0.0.0:4433` / `0.0.0.0:4434`，不得出现 `[::]`；`grep -E 'web_addr|api_addr' /var/apps/HFishLite/var/hfish/config.toml` 应为 `"0.0.0.0:…"`。
14. **IPv6 开关生效**：应用设置向导开启 IPv6 并保存 → 重启应用 → `ss -ltnp` 出现 `[::]:4433`；再关闭 → 重启 → 恢复仅 IPv4。开关持久化在 `/var/apps/HFishLite/var/.fpk_state`（`ipv6=`、`bind_addr=`）。
15. **root 残留回收**：安装完成与每次启动后 `ps -o pid,user,args -C hfish`（或 `ls -l /proc/*/exe 2>/dev/null | grep hfish`）中不应存在 `root` 拥有的 HFish 进程；若手工以 root 起一个 HFish，再执行应用中心“启动”应自动回收，执行 `cmd/main status` 应返回退出码 3 并提示 root 残留。
16. **`/proc` 归属判定覆盖软链路径**：手工执行 `/usr/share/hfish/hfish -c /var/apps/HFishLite/var/hfish/config.toml`（以 HFishLite 身份）后，`cmd/main stop` 与卸载脚本都应能识别并停止该进程（旧版 `pgrep -f` 在此场景会漏判）。
17. **卸载策略文件清理**：卸载后 `/var/apps/HFishLite/var/.lowport_disabled` 与 `.fpk_state` 应被删除（保留数据时也删除这两个状态文件）。

## 12.1 安装/启用失败时的日志位置（1.0.3 起，1.0.4 增强获取安装包诊断，1.0.5 增强启动失败诊断，1.0.6 增强监听地址/IPv6 诊断）

| 位置 | 内容 |
| --- | --- |
| `/var/apps/HFishLite/var/install-debug.log`（即 `${TRIM_PKGVAR}/install-debug.log`） | 引导段、安装阶段与**获取安装包**的完整诊断日志：时间戳、PID、阶段（`HFISH_STAGE`）、TRIM 变量、命令可用性、4433/4434 端口占用、`/usr/share/hfish` 状态、`hfish_locate_common` 每个候选路径的检测结论，以及 1.0.4 新增的 `ACQUIRE ...` 逐通道记录（`src` / `engine` / `dns` / `http` / `remote_ip` / `rc` / `bytes` / `cost` / `free` / 原因分类），1.0.5 起启动失败还会在此追加 `==== start-failed @ <时间> ====` 段，包含 `hfish_version_state_dump`（版本目录 / `version` 标记 / `config.toml` 版本 / 升级包）、缺失版本目录判定，以及 `logs/fpk-main.log`、`logs/hfish.log`、`hfish.log`、`server.log` 的尾部 |
| `/var/apps/HFishLite/var/info.log`（即 `${TRIM_PKGVAR}/info.log`） | `curl` 的 stderr（追加写入）与 `wget` 的完整 `-S` 输出（每行前缀 `[wget] `，含响应头与错误文本），用于判断 TLS/证书、重定向、4xx/5xx 细节 |
| `TRIM_TEMP_LOGFILE`（平台提供，路径由飞牛安装时注入，为空则退化为 stderr） | 应用中心展示的错误文本；1.0.4 起失败提示尾部一定带"（分类：XXX）"与逐通道尝试汇总，并指向 `install-debug.log` |
| 应用中心手动安装界面 | 仅展示失败摘要，详细原因需配合上面两个日志 |

排查顺序：`install-debug.log` 里先找 `ACQUIRE step=begin`，再看每个 `ACQUIRE src=` 行的 `->` 后原因分类——`DNS_RESOLVE_FAIL`/`CONNECT_FAILED`/`TIMEOUT` 属网络侧，`TLS_CERT_FAIL` 属证书或系统时间，`HTTP_ERROR` 看 `http=` 状态码，`PACKAGE_SIZE_TOO_SMALL` 多是下载被截断或网关返回了登录页，`DIR_NOT_WRITABLE`/`DISK_INSUFFICIENT`/`WRITE_FAIL` 属本机存储侧，`ELF_ARCH_MISMATCH` 说明下载到了另一个架构的包。

## 12.2 设备上定位本次 `acquire_package` 失败的命令

以下命令在飞牛 NAS 的 SSH（root）里执行，只读、不改系统状态。

```bash
# 1) 看安装到底停在哪一步、失败分类
grep -n "installer.acquire_package\|ACQUIRE step=begin" /var/apps/HFishLite/var/install-debug.log | tail -n 20

# 2) 逐通道尝试明细（1.0.4 新增，旧包没有这行）
grep -n "ACQUIRE src=" /var/apps/HFishLite/var/install-debug.log | tail -n 20

# 3) 直接看原因分类与诊断字段（dns/http/rc/bytes/cost/free）
grep -nE "分类：|dns=\[|http=|rc=|bytes=|cost=" /var/apps/HFishLite/var/install-debug.log | tail -n 40

# 4) curl / wget 的底层报错（TLS、重定向、4xx/5xx 细节）
grep -nE "^\[wget\]|curl:|SSL|certificate|HTTP/" /var/apps/HFishLite/var/info.log | tail -n 40

# 5) 平台侧用户可见错误文本
grep -nE "获取 HFish|acquire_package|失败" "$TRIM_TEMP_LOGFILE" 2>/dev/null | tail -n 20
```

直接验证下载源连通性（用于判断是设备网络问题还是包源问题）：

```bash
# 6) DNS 解析
getent hosts hfish.cn-bj.ufileos.com || nslookup hfish.cn-bj.ufileos.com

# 7) TCP/TLS 握手与 HTTP 状态码（不落盘，只看头部）
curl -sSI --connect-timeout 10 --max-time 30 https://hfish.cn-bj.ufileos.com/hfish-3.3.6-linux-amd64.tgz

# 8) 证书链是否被系统信任、系统时间是否正确
curl -sS -v --connect-timeout 10 -o /dev/null https://hfish.cn-bj.ufileos.com/ 2>&1 | grep -E "subject|issuer|SSL certificate|expire"
date -u

# 9) 换 wget 再试一次（1.0.4 的第二个通道）
wget -S --timeout=30 --tries=2 -O /dev/null https://hfish.cn-bj.ufileos.com/hfish-3.3.6-linux-amd64.tgz 2>&1 | grep -E "HTTP/|ERROR|证书|Certificate"

# 10) 备用源是否可达（主源不通时脚本会自动切到这里）
curl -sSI --connect-timeout 10 --max-time 30 https://hfish.cn-sh2.ufileos.com/hfish-3.3.6-linux-amd64.tgz

# 11) 缓存目录与剩余空间（对应 DIR_NOT_WRITABLE / DISK_INSUFFICIENT）
ls -ld /var/apps/HFishLite/var/cache; touch /var/apps/HFishLite/var/cache/.probe && rm -f /var/apps/HFishLite/var/cache/.probe
df -Pm /var/apps/HFishLite/var | tail -n 1

# 12) 缓存里是否有半截包（旧版可能反复复用它）
ls -l /var/apps/HFishLite/var/cache/
```

若第 7 步就失败而第 9 步成功 → 设备 `curl` 的 CA 库或 TLS 环境异常（1.0.4 会自动回退 `wget`）；若两步都 403/404 → 包名或版本号与源站不一致；若返回 200 但 `Content-Length` 明显小于 50MB → 网关/运营商劫持返回了拦截页。

## 12.3 启用（`init`）阶段启动失败时的定位命令（1.0.5 新增）

1.0.4 在设备上的失败现象是"4433 在 120 秒内未就绪 → 回滚"，但真因是版本目录错位与系统路径残留。以下命令在飞牛 NAS 的 SSH（root）里执行，只读为主。

```bash
# 1) 实际部署的版本目录（应只有本次部署的版本，如 3.3.6）
ls -1 /vol1/@appdata/HFishLite/hfish/ | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

# 2) version 标记里的版本值（1.0.5 会在启动前把它对齐到部署版本）
cat /vol1/@appdata/HFishLite/hfish/version 2>/dev/null

# 3) config.toml 里 [default] 段的版本与监听地址
grep -nE '^(version|web_addr|api_addr)' /vol1/@appdata/HFishLite/hfish/config.toml

# 4) 是否残留在其它版本的升级包（1.0.5 会移入 quarantine，不删除）
ls -l /vol1/@appdata/HFishLite/hfish/server-*.tgz 2>/dev/null
ls -l /vol1/@appdata/HFishLite/quarantine/ 2>/dev/null

# 5) 系统路径 /usr/share/hfish 是软链还是实体残留
ls -ld /usr/share/hfish; readlink -f /usr/share/hfish

# 6) 主程序日志里是否出现版本目录缺失（1.0.5 会把这个判定写进错误提示）
tail -n 50 /vol1/@appdata/HFishLite/hfish/logs/fpk-main.log | grep -E 'not found version dir|version|Terminated'
tail -n 200 /vol1/@appdata/HFishLite/install-debug.log | sed -n '/start-failed/,$p'

# 7) 监听与进程（启动前后各看一次）
ss -ltnp | grep -E ':4433|:4434'
ps -o pid,user,args -C hfish
```

判读：第 1 步列出的版本与第 2、3 步的版本不一致 → 版本状态错位（1.0.5 已自动对齐，仍不一致说明部署不完整）；第 5 步为实体目录 → 系统路径残留（1.0.5 会隔离后重建软链）；第 6 步出现 `not found version dir[...]` → 主程序仍在找不存在的版本目录，`install-debug.log` 的 `start-failed` 段会直接给出缺失目录、实际部署版本、启动程序路径与 `version`/`config.toml` 版本值。

## 12.4 开启 IPv6 后的验证与排查命令（1.0.6 新增）

前提：在应用设置里开启「IPv6 监听」并重启应用（或重新「启用」）。以下命令在设备终端（SSH）执行。

```bash
# 1) 确认 kernel 是否支持 IPv6、以及 bindv6only 当前值（只作解释，不需要改）
ls -l /proc/net/if_inet6
cat /proc/sys/net/ipv6/bindv6only
ip -6 addr show scope global

# 2) 确认策略与实际写入的监听地址（开启后应为 ":4433" / ":4434"，不是 ":::4433"、也不是 "[::]:4433"）
cat /vol1/@appdata/HFishLite/.fpk_state
grep -E '^(web_addr|api_addr)' /vol1/@appdata/HFishLite/hfish/config.toml

# 3) 确认实际监听：应在 4433/4434 上同时具备 IPv4 与 IPv6（Go 双栈通常显示 *:4433 或 [::]:4433）
ss -ltnp | grep -E ':4433|:4434'

# 4) 双栈连通性实测：两条都必须返回 HTTP/... 头
curl -k -I https://127.0.0.1:4433/web/
curl -k -g -I "https://[::1]:4433/web/"

# 5) 用设备对外地址再测一次（把 <IPv4> / <IPv6> 换成设备实际地址）
curl -k -I https://<IPv4>:4433/web/
curl -k -g -I "https://[<IPv6>]:4433/web/"

# 6) 若第 4 步只有 IPv6 通、IPv4 不通：看是否是手工写成了 [::]:4433
grep -nE 'web_addr|api_addr' /vol1/@appdata/HFishLite/hfish/config.toml | cat

# 7) 失败时看诊断：1.0.6 会把实际地址、bindv6only、期望/实际协议族与 config.toml 全文写入这里
grep -nE 'listen-diag|preflight|start-failed|listen-family' /vol1/@appdata/HFishLite/install-debug.log | tail -n 40
tail -n 200 /vol1/@appdata/HFishLite/install-debug.log

# 8) 主程序是否因为地址非法直接退出（too many colons / bind: cannot assign requested address）
tail -n 60 /vol1/@appdata/HFishLite/hfish/logs/fpk-main.log
```

判读：

- 第 3 步只有 `[::]:4433` 或 `*:4433` 但第 4 步 IPv4 `curl` 失败 → 真实原因多为防火墙或 `bindv6only` 语义，1.0.6 的 `listen-family` 判定会在弹窗里直接指出「期望 v4 v6 / 实际只有 v6」。
- 第 8 步出现 `too many colons in address` → `config.toml` 里仍是旧包写下的 `:::4433`，重启应用（`ensure_config` 会按当前策略重写）或重新保存一次应用设置即可修正。
- IPv6 对外不可达但本机 `[::1]` 可达 → 属网络侧问题：确认 `ip -6 addr` 有全局地址、`ip6tables`/`nft` 放行 4433/4434，以及上游路由是否分配了 IPv6 前缀。

## 13. 构建与版本管理

```powershell
cd C:\Users\54564\fpkbuild\hfish-lite
& C:\Users\54564\fpkbuild\fnpack-1.3.4-windows-amd64.exe cert status   # 确认开发者证书可用
& C:\Users\54564\fpkbuild\fnpack-1.3.4-windows-amd64.exe build          # 输出 HFishLite.fpk
```

- `fnpack build` 固定输出 `HFishLite.fpk` 并覆盖同名文件，发布前重命名为 `HFishLite<版本>.fpk`（如 `HFishLite1.1.1.fpk`），目录中不保留同版本号的第二份包。
- 签名后不得再修改包内文件；改动应用内容必须重新 `fnpack build`。
- `--nosign` 仅用于本地调试，不能用于提交审核。
- 版本升级时需同步修改 `manifest` 的 `version` 与 `changelog`；1.0.10 起 `changelog` 只保留当前版本一条（历史条目不累积），`desc` 控制在 300 字以内。
*（内容由AI生成，仅供参考）*
*（内容由AI生成，仅供参考）*
*（内容由AI生成，仅供参考）*
*（内容由AI生成，仅供参考）*
