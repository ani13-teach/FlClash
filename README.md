# FlClash · Sticky 分支

基于 [chen08209/FlClash](https://github.com/chen08209/FlClash) 的 Flutter 代理客户端，支持 Android、Windows、macOS 和 Linux。本分支增加 Sticky 故障转移，沿用上游 [GPL-3.0](LICENSE)；来源与修改记录见 [UPSTREAM.md](UPSTREAM.md)。

**简体中文** · [English](README_EN.md)

## 下载与使用

从[本分支 Releases](https://github.com/ani13-teach/FlClash/releases)获取对应系统和架构的安装包。[上游发行版](https://github.com/chen08209/FlClash/releases)单独维护，不包含本分支的全部改动。

1. 导入自己的兼容订阅或配置文件，应用不提供代理节点。
2. 选择配置与代理组，按需开启系统代理或 VPN／TUN。
3. 使用 Sticky 时，将 [tool/sticky_override.js](tool/sticky_override.js) 添加到订阅脚本覆写并应用配置。

Sticky 需要本分支的修改版 Core。当前节点健康时保持选择，故障后切换到可用候选，原节点恢复后保持现有选择。探测地址、间隔和失败确认设置见 [Sticky 使用说明](tool/sticky-failover.md)。

![上游客户端界面参考](snapshots/preview.png)

## 功能

- 订阅与配置导入、代理组和规则管理。
- Sticky 故障转移、探测设置与选择状态保存。
- 连接历史、日志、延迟测试及规则转移。
- 脚本覆写与导出、WebDAV 备份同步。
- 深浅色主题与多平台界面。

Android VPN 与桌面 TUN 需要相应系统授权。升级前先保存配置和备份，反馈日志时遮蔽订阅 token、节点口令与 WebDAV 凭据。

## 开发

工具链基准：Flutter 3.47.1、Go 1.26.4、Rust 1.95.0。Android 另需 JDK 17、SDK 36 与 NDK 28.2.13676358；桌面构建需各系统的 Flutter 原生开发工具。

~~~sh
git clone https://github.com/ani13-teach/FlClash.git
cd FlClash
git -c url.https://github.com/.insteadOf=git@github.com: submodule update --init --recursive
flutter pub get
flutter devices
flutter run -d <设备ID> --dart-define=APP_ENV=dev
~~~

初始化命令仅对本次调用把 GitHub SSH 地址改为 HTTPS，不修改全局 Git 配置。

~~~sh
flutter analyze --no-fatal-infos
flutter test --reporter expanded
node --test tool/sticky_override_test.cjs
~~~

完整构建、签名和打包步骤见 [PROJECT.md](PROJECT.md) 与[开发命令](.agents/commands.md)。Android 正式包需要自己的签名；缺少配置时会回退到开发包名和签名，需在分发前核对。

## 来源与许可

感谢 FlClash、mihomo 及其贡献者。本分支修改 Go Core 封装与客户端逻辑，底层 Core 来源由 [.gitmodules](.gitmodules) 固定；依赖包与本地插件保留各自授权。

本项目使用 [GNU GPL v3](LICENSE)。分发修改版时提供对应源码和必要许可文件。本分支的问题请提交到本仓库，上游社区负责上游发行版。
