---
id: CHG-APP-ONLY-20261003
status: in-review
owner: "AppSwitcher 项目 owner"
upstream: [SPEC-001]
---

# 应用级切换收敛

后续交付：owner 反馈体验通过后，于同日另行授权重新打包安装。0.5.5 已安装并启动，实际制品、安装后检查及焦点风险见[本机交付记录](local-application-only-release-0.5.5.md)。下文保留最初源码轮的原始验证和未安装边界。

## 目标与范围

2026-10-03，owner 确认鼠标切换体验改善后提出：应用 / 窗口模式若不能稳定区分，尤其无法分别识别 Chrome 的跨桌面全屏窗口，就只保留应用级切换。风险 medium，覆盖 SPEC-001 AC-22 / TEST-024 / TKT-022。

- 用户面板只列运行中的普通应用进程，同一进程多个窗口仍占一个键位。不同运行实例不按显示名强行合并，保留原 PID 身份保护。
- 删除顶部模式控件、底部 Tab 提示及实际切模式代码。Tab / Shift-Tab 不改变映射、选择、外框，不枚举窗口、不激活应用。
- 保留鼠标首击修复、映射键、方向键 / Enter、Esc、面板移动、应用退出、设置、三主题、拖拽改键与引导开关。
- 用户错误不再引导到不存在的窗口模式。官网源码的介绍、套餐功能、FAQ 和产品范围同步为应用级切换；未发布到线上。
- 不修改窗口激活引擎、Chrome 辅助窗口过滤候选或研究证据。Core / Kit 的窗口模型与内部探针保留，不连接日常覆盖层。不宣称解决了 Chrome 跨 Space 逐窗切换。

Impeccable 按 distill 流程执行局部精简；保留既有品牌、主题、尺寸与布局，不做重新设计。无偏好 schema、权限、依赖变更，不修改用户设置。

## 实现与验证

`OverlayController` 只构建应用快照，移除窗口加载任务与模式分支；`OverlayPanel` / `OverlayView` 删除模式参数、回调及窗口展示文案；改键预览同步单一应用行为。窗口合成 UI 样本替换为长应用名与拥挤布局，底层窗口测试不删除。

命令从项目根执行，环境为 macOS 26.6.2 (25G83)、Apple Silicon、Swift 6.3.3。源码沿用既有 VERSION 0.5.4，未新增版本号。预览均为合成数据，不截取用户桌面。

| 检查 | 结果 |
| --- | --- |
| `swift build` | Debug 编译通过 |
| `swift run CoreTests` | 112 项通过，含一进程一应用入口、身份、38 键、拖拽映射和偏好保存 |
| `.build/debug/AppSwitcherApp --verify-appearance` | 28 项通过，含三主题偏好、尺寸与拖拽可见区域 |
| `.build/debug/AppSwitcherApp --verify-overlay-drag` | 修正测试定位后通过，含首击 global echo、Tab 保持快照、方向 / Enter、退出 / 设置、三主题和双屏拖动；最终 Release 复验另记 |
| `swift build -c release --product AppSwitcherApp` | 最终 Release 编译通过 |
| `.build/release/AppSwitcherApp --verify-overlay-drag` | 47 项通过，新增无障碍树确认模式控件缺失、Tab / Shift-Tab 保留选择及直接 Q 选择；保留首击回归、双向跨屏和退出 / 主题 / 设置检查 |
| `.build/release/AppSwitcherApp --verify-app-activation` | 首次 1/10 失败：最小化后返回 success 且一个窗口可见，但 250ms 后前台为 driver；第二轮 4/10 失败，含前台为 ChatGPT 的外部焦点变化。未视作通过 |
| `/Applications/AppSwitcher.app/Contents/MacOS/AppSwitcher --verify-app-activation` | 旧安装版对照 10/10 通过；只执行隔离探针，不替换或退出原安装 |
| `APPSWITCHER_OUTPUT=/tmp/AppSwitcher-AppOnly-Verification-20261003.app scripts/build_app.sh` | 当前同一源码临时 Release/local `.app` 构建、品牌检查、本地自签名及严格验签通过；不是 DMG/PKG 或官网正式包 |
| `/tmp/AppSwitcher-AppOnly-Verification-20261003.app/Contents/MacOS/AppSwitcher --verify-app-activation` | 10/10 通过；含可见 / 最小化 / 最后窗口关闭 / 隐藏、同包辅助进程、同可执行文件 accessory 与多实例保守拒绝 |
| `.build/debug/AppSwitcherApp --render-preview /tmp/appswitcher-app-only-20261003` | 三主题共 60 张生成；目视三主题普通布局、石墨 760×430 引导、银瓷 760×430 的 38 个长名称、烟晶 1040×520 退出控件，共 6 张，无本轮新增裁切或重叠 |
| `node --check web/static/app.js` | 通过；仅修改官网文案，不代表网站端到端验收或已上线 |
| Impeccable `detect --json web/static/app.js web/templates/index.html` | 返回空结果；Django static 模板路径无法解析，颜色 / CSS 检查不完整，本轮没有修改 CSS |
| `python3 .framework/scripts/check_framework.py --root .` / `git diff --check` | 137 个 Markdown，0 错误、0 警告；diff 检查通过 |

首次失败保留：移除模式条后，旧主题按钮固定坐标不再命中；首次改用完整 `NSAccessibilityProtocol` 仍无法遍历 SwiftUI 的无障碍节点。探针改为从 hosting content 通过公开无障碍 selectors 读取名称与框后，实际点击主题通过。不通过放宽断言或跳过按钮验证解决。

应用激活的裸可执行文件失败不是由新 UI 探针复现的鼠标取消缺陷：此入口直接调用 Provider，不执行 OverlayController；本轮 Provider 和激活探针仅改了两条错误文案及对应断言。旧安装版与当前完整 `.app` 的对照通过，支持运行形态 / 焦点时序相关的判断，但不证明裸进程失败的唯一根因。未改激活算法、增加重试或放宽断言；此限制由 TKT-008 跟踪，后续发布仍须使用完整应用包验收，不以一次对照通过声称所有环境稳定。

## 交付边界

本轮是源码与本地验证，不替换 `/Applications/AppSwitcher.app`、不生成新安装包、不提交或推送、不部署官网。保留已有 0.5.4 版本候选和其他未提交工作。完整 VoiceOver、输入法、全量第三方 App 兼容与性能不由本轮合成检查替代；先前鼠标实际复现和修复证据见[鼠标首击记录](mouse-first-click-diagnosis-2026-10-03.md)。
