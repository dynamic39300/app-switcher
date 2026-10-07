---
id: REL-001-APP-ONLY-055
status: released
owner: "AppSwitcher 项目 owner"
upstream: [SPEC-001, DESIGN-001, TASKS-001]
---

# 0.5.5 本机测试版交付

## 范围与授权

2026-10-03，owner 反馈上一轮体验无明显问题，要求卸载当前安装、重新打包并安装最新版本继续测试。本轮由 Codex 执行，只更新本机，不提交 / 推送 Git、不部署官网、不对外发布。版本从工作区候选 0.5.4 升为 0.5.5，避免与已有 Chrome 诊断包混淆。

包含[鼠标首击修复](mouse-first-click-diagnosis-2026-10-03.md)及[应用级切换收敛](application-only-2026-10-03.md)。删除应用 / 窗口模式控件与 Tab 切模式；保留拖拽改键、三主题、设置、应用退出和原快捷键。Chrome 同一进程的多个窗口只占一个应用入口，不承诺指定窗口或跨 Space 逐窗切换。底层窗口诊断代码保留，但不连接日常面板。

本轮不再修改功能算法，无配置 schema、依赖或数据迁移。个人配置、辅助功能权限、登录项和账号数据不清除。本地签名为 `AppSwitcher Dev`，未公证，不是官网正式分发包。自审不能替代独立兼容性验收。

## 制品身份

- 环境：macOS 26.6.2 (25G83)、Apple Silicon、Swift 6.3.3；Release/local/arm64，commerce mode 为 local。
- 源码：`320af1880b424c5a4f9c5d477512d71aed314ece` 加未提交工作区；`workingTreeModified=true`，不是该 commit 的干净重建。
- 源摘要：`0f477eec9a505c897e913920faed26c822769071d8250037e919e348b3996a7a`。溯源位于应用 `Contents/Resources/build-provenance.json`。
- 候选：`~/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.5.5-local-test-20261003.app`。
- DMG：`~/Downloads/AppSwitcher-0.5.5-local-test-20261003.dmg`；SHA-256 `864e35146463cb160a49fed505b460b94d039e42f41e299fbe51d35b2845bf52`。
- 安装：`/Applications/AppSwitcher.app`；签名后二进制 SHA-256 `71332c7bef2a545bf232c6435d70ebbe2cf4144614df92f2f0721e61b6a89e0b`。

## 构建与检查

命令从项目根执行。`CANDIDATE` 表示上述候选绝对路径，`DMG` 表示上述安装包绝对路径。

| 命令 / 检查 | 实际结果 |
| --- | --- |
| `APPSWITCHER_BUILD_KIND=local APPSWITCHER_CONFIGURATION=release APPSWITCHER_COMMERCE_MODE=local APPSWITCHER_OUTPUT="$CANDIDATE" scripts/build_app.sh` | Release 构建、源码漂移校验、品牌检查、本地自签名及严格验签通过 |
| `swift run -c release CoreTests` | 112/112 通过 |
| `python3 scripts/test_app_bundle.py` | 11/11 通过 |
| 候选 `--verify-appearance` | 28/28 通过 |
| 候选 `--verify-shortcuts` | 20 项断言及汇总通过；非排他快捷键冲突检测仍有既有边界 |
| 候选 `--verify-overlay-drag` | 47/47 通过，含首击全局鼠标事件回声、无模式控件、Tab 保持状态、键盘、设置、三主题及实际双屏拖动 |
| 候选 `--verify-app-activation` 首轮 | 1/10 失败：visible 场景返回 success、窗口可见，但前台为 Chrome PID 6599，不是 fixture PID 29129；其余九项通过 |
| 同一候选单独复测 `--verify-app-activation` | 10/10 通过；未改代码、断言或等待时长，不用本次通过覆盖前次失败或证明根因 |
| `bash scripts/package_local_preview.sh "$CANDIDATE" "$DMG"` | 品牌、签名及 `hdiutil verify` 通过，生成新 DMG |
| 从 DMG 提取后 `diff -rq`、`codesign --verify --deep --strict` | 安装内容与挂载的 DMG 内应用一致，严格验签通过；之后卸载挂载卷 |
| `python3 .framework/scripts/check_framework.py --root .` / `git diff --check` | 138 个 Markdown，0 错误、0 警告；diff 检查通过 |

首轮焦点失败保留为 TKT-008 风险，现有信息不足以判定是用户交互、外部应用抢焦点或激活时序缺陷。之前裸可执行文件的波动另见收敛记录。本次是供 owner 继续测试的本机交付，不据此声称所有窗口状态、第三方 App 或全屏环境均稳定。

## 安装后验证与回退

2026-10-03 13:40 左右（Asia/Shanghai），正常退出旧进程 PID 96238，将旧 0.5.3 移至 `~/.Trash/AppSwitcher-0.5.3-replaced-20261003-133901.app`，再把从新 DMG 提取的完整应用放入 `/Applications/AppSwitcher.app`，没有叠加覆盖旧 bundle。旧下载包没有批量删除。

以 `open -a /Applications/AppSwitcher.app --stdout /tmp/appswitcher-0.5.5-startup.log --stderr /tmp/appswitcher-0.5.5-stderr.log --args --show-switcher` 启动。日志确认 0.5.5、辅助功能授权有效、组合快捷键注册成功、F→J 启用。

临时原生 AX / CGEvent 脚本 `/tmp/appswitcher-verify-installed-0.5.5.swift` 实际验证：仅一份 AppSwitcher、安装路径及版本正确、面板初始前台、Esc 关闭、真实 ⌘E 按下 / 松开重新唤出，AX 中有设置与应用入口、没有旧模式按钮。结果 `PASS`，新版 PID 36086；未截取或记录用户窗口标题。面板留给 owner 使用。

替换前后 `shortcuts.json`、`key-mapping.json`、`appearance.json` 的 SHA-256 分别保持 `117e3fb6f27536e27519cae6224652f0eb4d3f5474dee66b0b65783ceb8d2054`、`b467bbf25491d0cc16fbedbc6bb07bf2bded734675bc797ee7f4429604f0342a`、`8ade18b84bc66ea2f11d617d1b9f09bcd59a025ebe53bd7b36f7ba42bb9cb0bc`。当前唤出键仍为 ⌘E。

观察：owner 在日常使用中继续测试，重点是最小化 / 关闭窗口后的首次鼠标点击。如再次出现面板消失但目标未呈现，保留步骤并重新诊断；完整第三方矩阵、VoiceOver、输入法、全屏 / 多桌面及性能仍归 TKT-008。本轮安装后没有重复操控用户其他应用，合成测试不代替现场验收。

回退：正常退出 0.5.5，把当前应用移至另一个可恢复位置，再将上述废纸篓中的 0.5.3 恢复至 `/Applications/AppSwitcher.app` 并启动。个人配置无需删除或迁移；本轮未执行实际回退，也不清空废纸篓。
