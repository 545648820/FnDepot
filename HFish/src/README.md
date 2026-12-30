# HFish 蜜罐（`HFish`）FPK 打包工程

本目录是「HFish 蜜罐」飞牛 fnOS 应用（`appname=HFish`）的 FPK 打包工程，用于把微步在线 HFish 3.3.6 官方发行版封装为 fnOS 第三方应用（双架构，`platform=all`）。

## 工程结构

| 路径 | 说明 |
| --- | --- |
| `manifest` | 应用清单：`appname=HFish`、`version=1.0.0`、`platform=all`、`service_port=4433`、`desktop_uidir=ui`、`desktop_applaunchname=HFish.Application` |
| `wizard/install` | 安装向导（单步「HFish 蜜罐部署须知」，仅提示文本：管理台地址与默认账号、蜜罐端口占用说明、root 运行与数据目录说明、授权与合规提醒） |
| `cmd/install_init` | 安装前钩子：环境与架构检测，选择 `app/x86` 或 `app/arm` |
| `cmd/install_callback` | 安装回调：落盘数据目录、建立 `/usr/share/hfish` 软链、按架构启用原生程序 |
| `cmd/main` | 应用启停入口（启动 / 停止 / 状态） |
| `cmd/config_init`、`cmd/config_callback` | 应用设置钩子 |
| `cmd/upgrade_init`、`cmd/upgrade_callback` | 升级钩子 |
| `cmd/uninstall_init`、`cmd/uninstall_callback` | 卸载钩子（移除软链，不删除用户数据目录） |
| `config/privilege` | 运行身份：`run-as=root`（蜜罐需监听 1024 以下端口） |
| `config/resource` | 数据共享声明（空） |
| `app/ui/config` | 桌面图标入口：HTTPS 直连 `https://<NAS 地址>:4433/web/`，不接飞牛统一网关 |
| `ICON.PNG`、`ICON_256.PNG` | 应用图标 |

## 未入库内容（构建前需自行准备）

`app/x86`、`app/arm` 下是 HFish 3.3.6 官方发行版的运行内容（`server`、`hfish`、client 程序、`static`、`db`、`i18n`、`config.init.toml`、`version` 等），合计约 450 MB，属官方闭源发行包，不放入本仓库。构建前请：

1. 从官方渠道获取 HFish 3.3.6 发行包；
2. 解压后分别放入 `app/x86`（linux-amd64）与 `app/arm`（linux-arm64）；
3. 两个目录结构须与官方发行版一致（顶层含 `server`、`hfish`、`static/`、`db/`、`i18n/`、`config.init.toml`、`version`）。

## 构建

使用 `fnpack 1.3.4`，在工程根目录执行：

```text
fnpack build -d ./hfish-all --cert developer.crt --key developer.key
```

未签名（仅本地测试）时去掉 `--cert` / `--key` 或加 `--nosign`。构建成功后把产物重命名为 `HFish_<版本>.fpk`，与仓库内 `HFish/HFish_1.0.0.fpk` 的命名保持一致。

## 与已发布版本的关系

`HFish/HFish_1.0.0.fpk`（`platform=all`，双架构）由本工程构建；发布包的校验值与安装说明见上级目录 `README.md`。安装、使用与授权注意事项同样见上级目录 `README.md`。

## 免责与授权

HFish 为微步在线（ThreatBook）出品的蜜罐产品，本工程是在飞牛 fnOS 上的独立打包工程，与微步在线无隶属或背书关系。官方发行版为闭源软件，请自行确认其许可条款；仅可用于自有网络或已获书面授权的防护与安全测试，严禁用于任何非法用途。
