# 变更记录

本文件记录 `HFishLite`（HFish 蜜罐（轻量版））的版本变更。格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，版本号遵循 [SemVer](https://semver.org/lang/zh-CN/)。本仓库自 1.0.9 起收录该应用，1.0.8 及更早版本的记录不在本文件中。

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
- 安装向导新增「网络监听」步骤（`wizard_enable_ipv6` / `wizard_bind_addr` / `wizard_bind_custom`），安装回调新增 `hfish_apply_wizard_network` 把选择写入初始 `config.toml` 并持久化监听策略，安装后仍可在「应用设置 → 网络监听」修改。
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
- 新增 `wizard_bind_custom`（`text`）：仅接受四段 0–255 的 IPv4，不允许带端口与 IPv6，留空按「自动」处理。

### 修复

- 选定具体网卡时的协议族判定收敛为只要求 IPv4 就绪（`hfish_expect_families`），避免在关闭 IPv6 的场景下误判启动失败。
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
