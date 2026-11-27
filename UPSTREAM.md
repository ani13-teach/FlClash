# 上游来源与修改记录

- 上游：[chen08209/FlClash](https://github.com/chen08209/FlClash)。
- 许可证：[GNU GPL v3](LICENSE)，保留上游版权与源码文件头。
- 已核对的共同祖先：[c7be7023d33615cb624148d41414f80a7d96cede](https://github.com/chen08209/FlClash/commit/c7be7023d33615cb624148d41414f80a7d96cede)。
- 本分支记录截至 [f9a2ee08bc1b2c20a205be2ac75c0e4592f39f02](https://github.com/ani13-teach/FlClash/commit/f9a2ee08bc1b2c20a205be2ac75c0e4592f39f02)，修改日期 2026-11-02；完整日期与作者见提交历史。

## 修改范围

- `core/sticky*.go`：Sticky 状态、探测、失败确认和故障转移。
- `tool/sticky_override.js` 与客户端配置：Sticky 代理组生成及探测参数。
- `lib/` 与 Android 状态模型：选择状态、规则转移、脚本导出及连接历史。
- `PROJECT.md`、`.agents/`：本分支使用和维护说明。

底层 mihomo 使用 [.gitmodules](.gitmodules) 指定的 `chen08209/Clash.Meta` 分支；根仓库的 gitlink 固定实际提交。Flutter、Rust、本地插件及其他依赖按各自许可证使用。

上游与本仓库分别维护发布包和支持入口。当前应用保留 FlClash 包名与资源，README 用 Sticky 分支区分身份；升级前核对安装包来源、包名和签名。
