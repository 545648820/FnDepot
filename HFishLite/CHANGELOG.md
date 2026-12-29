# 变更记录

本文件记录 `HFishLite`（HFish 蜜罐（轻量版））的版本变更。格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，版本号遵循 [SemVer](https://semver.org/lang/zh-CN/)。本仓库自 1.0.9 起收录该应用，1.0.8 及更早版本的记录不在本文件中。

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
