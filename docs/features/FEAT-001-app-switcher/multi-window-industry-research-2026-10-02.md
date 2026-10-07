---
id: RES-003
status: research
date: 2026-10-02
upstream: [SPEC-001, RES-002, ADR-0001]
---

# macOS 同一 App 多窗口与跨 Space / 全屏精确切换：公开能力调研

## 范围与结论

本稿讨论第三方 App 的窗口发现、目标身份、聚焦和跨 Space / 全屏行为；不改变现有产品契约或代码。2026-10-02 联网核对 Apple API 文档、GitHub 开源项目的实际源码和一篇原始 HCI 论文。下文将**文档保证**、**开源实现事实**、**本项目现场观察**与**待验证推断**分开。没有读取、记录或写入用户窗口标题及内容。

**结论：公开 API 可以在目标 App 暴露可操作 AX 窗口时精确指向该窗口，并通过前台 PID 与 `AXFocusedWindow` 读回核验；但本次来源不能证明纯公开 API 能完整发现、映射并切换所有其他 Space / 全屏窗口。** `CGWindowListOption.optionAll` 可列屏上与屏外窗口 ID，却不提供可操作的 AX 对象；`SCWindow.windowID` 属于捕获对象，也没有“聚焦此窗口”操作。Apple 文档没有给出通用的公开 CGWindowID → AXUIElement 桥接或按 Space ID 切换第三方窗口的接口。这里的“没有找到”是本次已查文档的证据边界，不是断言未来或全部系统版本绝无其他途径。[Apple AX 窗口属性](https://developer.apple.com/documentation/applicationservices/kaxwindowsattribute)、[CG optionAll](https://developer.apple.com/documentation/coregraphics/cgwindowlistoption/optionall)、[SCWindow](https://developer.apple.com/documentation/screencapturekit/scwindow)、[NSWindow CollectionBehavior](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct)

对当前 FEAT-001，宜继续把 App 级入口当作未能证明窗口完整性时的诚实回退；跨 Space 精确窗口能力须经受控矩阵实测后，才考虑扩大承诺。现有 [SPEC-001](spec.md) 和 [0.5.4 Chrome 诊断](chrome-window-diagnosis-0.5.4.md) 已记录：两个 Chrome 全屏窗口处于不同桌面时，当前 AX 探针曾成功返回空列表；切到普通窗口所在桌面后返回两个可控对象。这是**本机特定现场观察**，不能推广为 Chrome 永远不暴露跨 Space AX 窗口，也不能由 0.5.4 辅助条修复推断问题已解决。

## 能力链与公共 API 边界

| 环节 | Apple 一手证据 | 能证明什么；不能证明什么 |
| --- | --- | --- |
| 取得 AX 窗口 | [`kAXWindowsAttribute`](https://developer.apple.com/documentation/applicationservices/kaxwindowsattribute) 是应用级“推荐”窗口对象数组；[`AXUIElementCopyAttributeValue`](https://developer.apple.com/documentation/applicationservices/1462085-axuielementcopyattributevalue) 可返回无值、不支持、无效对象、通信失败或目标未实现等错误。 | 返回的对象可作为本次会话中的候选控制引用；“查询成功但空数组”不是跨 Space 的完整性证明。 |
| 只操作选中对象 | [`AXUIElementSetAttributeValue`](https://developer.apple.com/documentation/applicationservices/1460434-axuielementsetattributevalue)、[`kAXMinimizedAttribute`](https://developer.apple.com/documentation/applicationservices/kaxminimizedattribute)、[`kAXMainAttribute`](https://developer.apple.com/documentation/applicationservices/kaxmainattribute)、[`kAXRaiseAction`](https://developer.apple.com/documentation/applicationservices/kaxraiseaction)。 | 可尝试恢复、设主窗口和抬起指定 AX 对象，须逐项检查支持与返回值。`AXMain` 可为真而无键盘焦点；`AXRaise` 只保证达到目标 App 当时允许的最前层级，浮动窗可能仍在上方。 |
| 激活与读回 | [`NSRunningApplication`](https://developer.apple.com/documentation/appkit/nsrunningapplication)、[`activateAllWindows`](https://developer.apple.com/documentation/appkit/nsapplication/activationoptions)、[`kAXFocusedWindowAttribute`](https://developer.apple.com/documentation/applicationservices/kaxfocusedwindowattribute)。 | App 激活针对进程，`activateAllWindows` 会抬起该 App 全部窗口，不接收外部具体窗口目标。先请求目标 App 前台，再核对 PID 与 focused AX 对象；API 调用成功本身不等于目标窗聚焦成功。 |
| 异步与权限 | [`AXUIElementPerformAction`](https://developer.apple.com/documentation/applicationservices/1462091-axuielementperformaction) 的 `cannotComplete` 可由超时引起，动作可能已执行；[`AXIsProcessTrustedWithOptions`](https://developer.apple.com/documentation/applicationservices/1459186-axisprocesstrustedwithoptions) 可检查辅助功能信任。 | 失败、超时和已执行但未回包要分开处理，最后以读回状态判定；窗口级 AX 路径需要用户授权。 |
| 窗口清单 | [`CGWindowListCopyWindowInfo`](https://developer.apple.com/documentation/coregraphics/cgwindowlistcopywindowinfo)、[`optionAll`](https://developer.apple.com/documentation/coregraphics/cgwindowlistoption/optionall)、[必有字典键](https://developer.apple.com/documentation/coregraphics/required-window-list-keys)、[`kCGWindowNumber`](https://developer.apple.com/documentation/coregraphics/kcgwindownumber)。 | `optionAll` 列当前用户会话屏上及屏外窗口；字典含 window ID、owner PID 等。ID 只在当前用户会话唯一。它不是 AX 控制对象，也没有文档保证“屏外”覆盖所有全屏 / 其他 Space 场景或能直接聚焦某 ID。 |
| 录屏目录 | [`SCShareableContent`](https://developer.apple.com/documentation/screencapturekit/scshareablecontent) 与[过滤参数](https://developer.apple.com/documentation/screencapturekit/scshareablecontent/getexcludingdesktopwindows(_:onscreenwindowsonly:completionhandler:)) 提供“可捕获内容”；[`SCWindow.windowID`](https://developer.apple.com/documentation/screencapturekit/scwindow/windowid) 是 CG ID。[Apple 示例](https://developer.apple.com/documentation/screencapturekit/capturing-screen-content-in-macos) 首次使用要求 Screen Recording 授权。 | 可用于另行评估发现 / 预览，但目的和权限都不同于 AX 切换；`desktopIndependentWindow` 是捕获过滤器，不是跨桌面激活开关。即使取到 ID，也未解决公开的 ID→AX 对象映射。当前项目不申请录屏权限，不能把此路线直接计入现有能力。 |
| Space 观察与窗口策略 | [`NSWorkspace.activeSpaceDidChangeNotification`](https://developer.apple.com/documentation/appkit/nsworkspace/activespacedidchangenotification) 仅通知变化且无 `userInfo`；[`NSWindow.CollectionBehavior`](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct) 控制**本 App 自己**窗口的 Spaces / 全屏呈现策略。 | 可观察 Space 变化，或设置自己的面板是否跟随 Space；这两者都不是列出所有 Space、获取第三方窗口所属 Space，或指定目标 Space 的公共控制接口。 |

读 AX 标题与读 CG 窗口名不能混为一项权限。Apple [WWDC19 安全说明](https://developer.apple.com/videos/play/wwdc2019/701/) 将其他 App 的屏幕内容和窗口清单中的敏感信息纳入屏幕录制保护；这不等于“所有 AX 标题必需录屏”。无论何种通道，窗口标题都可能含隐私，当前项目只允许当前窗口模式的内存快照使用，不写入调研、日志或持久化文件。[项目隐私契约](spec.md)

## 方法比较

| 方法 | 识别同一 App 多窗口 | 跨 Space / 全屏 | 精确切换目标 | 权限与代价 | 对本项目的判断 |
| --- | --- | --- | --- | --- | --- |
| AppKit 进程激活 / reopen | 无窗口身份 | 系统和目标 App 自行决定呈现 | **App 级**，不承诺具体窗 | 不因激活本身要求 AX；目标 App 可改变行为 | 保留为明确的 App 入口。`activateAllWindows` 不适合冒充窗口级精确切换。[NSRunningApplication](https://developer.apple.com/documentation/appkit/nsrunningapplication) |
| 公开 AX 对象 | 能，取决于目标 App 的暴露与可写能力 | 可能随 App、系统、当前 Space 变化；无完整性保证 | 有对象时可尝试目标恢复 / 主窗口 / 抬起并读回 | 辅助功能授权、跨进程超时、对象失效 | 当前最符合项目隐私与公开 API 边界的窗口级路径；缺失对象时回退。[AXWindows](https://developer.apple.com/documentation/applicationservices/kaxwindowsattribute)、[AXRaise](https://developer.apple.com/documentation/applicationservices/kaxraiseaction) |
| CG 窗口清单 | ID / owner PID 可区分对象 | `optionAll` 包含屏外窗口，但应实测具体全屏覆盖 | **没有 CGWindowID→第三方聚焦动作** | 枚举有成本；名称 / 内容另涉隐私权限 | 可作匿名数量与 ID 诊断，不能仅按标题或几何猜接 AX 对象。[CG API](https://developer.apple.com/documentation/coregraphics/cgwindowlistcopywindowinfo) |
| ScreenCaptureKit | 可捕获目录含窗口 ID | `onScreenWindowsOnly=false` 的结果需在目标系统实测；文档未承诺可控性 | **无聚焦操作** | Screen Recording 授权与新的隐私范围 | 不是当前切换解法；若未来需要预览，须另行产品与权限决策。[SCShareableContent](https://developer.apple.com/documentation/screencapturekit/scshareablecontent) |
| AppleScript / System Events UI scripting | 可通过 UI 元素访问部分 App 窗口 | 仍基于辅助功能，目标 App 的脚本支持不一致 | 可模拟交互，不能提供通用、无歧义的 CG ID 切换 | 辅助功能授权；可能引入自动化权限与脆弱 UI 路径 | 适合作受控兼容实验，不作为通用精确切换保证。[Apple UI scripting guide](https://developer.apple.com/library/archive/documentation/LanguagesUtilities/Conceptual/MacAutomationScriptingGuide/AutomatetheUserInterface.html) |
| 私有 WindowServer / SLS + AX 桥接 | 开源项目能以 ID 追踪更多窗口 | 可查询 / 操作 Space 与跨 Space 焦点 | 经验上能力更强，仍需处理竞态 | 未文档化接口、系统升级兼容与分发风险 | 属于不同产品约束，不可拿其结果证明纯公开方案可行。[AltTab](https://github.com/lwouis/alt-tab-macos/blob/56891e08861e2d43fafb31d58a4c7fd9ba2289ec/src/switcher/state/Window.swift#L385-L423)、[Hammerspoon](https://github.com/Hammerspoon/hammerspoon/blob/23e387e2805a9890066366e0ac96c71b27f0cfd5/extensions/spaces/libspaces.m#L118-L126) |

## 开源实现核对

1. **AltTab** 的[窗口聚焦流程（固定 commit）](https://github.com/lwouis/alt-tab-macos/blob/56891e08861e2d43fafb31d58a4c7fd9ba2289ec/src/switcher/state/Window.swift#L343-L423)在跨 Space 路径使用 `_SLPSSetFrontProcessWithOptions` 指定 PID 与 CG window ID，再配合 key window、AX raise 和结果处理；源码注释直接解释公开激活 API 的限制。其[AX 包装](https://github.com/lwouis/alt-tab-macos/blob/56891e08861e2d43fafb31d58a4c7fd9ba2289ec/src/macos/api-wrappers/AXUIElement.swift#L96-L104)调用未公开的 `_AXUIElementGetWindow` 取得 CG ID。由此只能推出 AltTab 的**实际做法**，不能推出 Apple 对该行为作了公开 API 保证。
2. **Hammerspoon** 的[Space 模块源码（固定 commit）](https://github.com/Hammerspoon/hammerspoon/blob/23e387e2805a9890066366e0ac96c71b27f0cfd5/extensions/spaces/libspaces.m#L118-L126)调用 `SLSCopyWindowsWithOptionsAndTags`；[窗口所属 Space 与移动实现](https://github.com/Hammerspoon/hammerspoon/blob/23e387e2805a9890066366e0ac96c71b27f0cfd5/extensions/spaces/libspaces.m#L169-L190)使用 `SLSCopySpacesForWindows` / `SLSMoveWindowsToManagedSpace` 等私有函数。源码还注明其 Space 窗口 ID 清单包含大量非内容窗口，且不可见 Space 的 ID 未必可转为 `hs.window` 对象；全屏窗口不能照普通用户 Space 的方式移动。这证明“发现 ID”“得到可操作窗口对象”“切到该 Space”是不同问题。

Hammerspoon 的[窗口过滤器文档](https://www.hammerspoon.org/docs/hs.window.filter.html)还提供持续监视窗口创建、销毁、焦点与 Space 变化的路线；其[窗口 API 文档](https://www.hammerspoon.org/docs/hs.window.html#allWindows)明确指出普通 `allWindows()` 只返回当前 Mission Control Space 的窗口，并建议用过滤器跟踪其他 Space。对本项目，这提示可实验性地缓存已见过的 AX 对象并在关闭、重启、权限变化时失效，但不能由此保证冷启动时发现尚未访问过的全屏 Space，也不能跳过最终焦点读回验收。

HCI 背景仅参考 Card 与 Henderson 的原始论文 [*A multiple, virtual-workspace interface to support user task switching*（CHI/GI 1987 会议原站）](https://graphicsinterface.org/proceedings/gi1987/gi1987-9/)及[原文 PDF](https://interruptions.net/literature/Card-CHIGI87-p53-card.pdf)。论文讨论多虚拟工作区降低任务切换的窗口整理成本，但也带来导航与上下文恢复问题；这支持“精确目标必须能辨认、失败不能假装成功”的 UX 问题设定。它不是 macOS 实现，更不是任何 Apple API 的能力证据。可按该完整题名在 Google Scholar 检索；Scholar 页面本次无法由检索工具直接打开，文献内容已由会议原站和原文交叉核对。

## 可行验证计划（尚未执行）

1. **受控对象与矩阵。** 用无敏感标题的本地夹具建同进程两窗，分别测试：同一普通 Space、不同普通 Space、两个独立全屏 Space、普通与全屏混合、最小化、关闭 / 重建、双显示器“显示器具有单独空间”开关、Stage Manager 开关。随后用 Chrome 等目标 App 作人工复核，明确记录 macOS 构建、App 版本、权限、前后台和当前 Space 状态，不记录真实标题。版本至少覆盖项目最低支持的 macOS 15 与当前 macOS 26；缺少设备时标“未测”。
2. **只读发现对照。** 每次在当前 Space 与手动切换后的 Space 读取：AX 调用状态、窗口数量、对象角色 / subrole、可写与动作能力；CG `optionAll` 的目标 PID / 匿名 ID 数量；可选地在**单独授权的实验构建**比较 `SCShareableContent`，不捕获像素。目标是判明“对象缺席”“对象存在但不可控”“仅 CG / SC 可见”三类，而非以 CG 数量直接认定 AX 漏报。
3. **目标聚焦实验。** 只在取得明确 AX 对象且能力检查通过时，执行一次目标恢复、App 激活、设主窗口与 `AXRaise`；有界等待后读取前台 PID、`AXFocusedWindow` 是否为同一对象、Space 变化通知及实际目标是否可见。逐项记录成功 / 错误码 / 超时 / 焦点不符，不将 `activate` 或 `AXRaise` 返回成功计为最终成功；失效对象不按标题重新搜索替代窗。
4. **判定门槛。** 只有“可完整列出这组受控窗口、每个候选有独立可控对象、用户选中的对象成为前台 focused window 且可见”才算该场景精确切换通过。任一对象缺席或身份连接有歧义则整个 App 回退入口；若已执行选择但焦点不符，报告失败，不计成功。重复从每个 Space 发起并覆盖动画中、快速连按和切换期间关闭窗口，以识别竞态。
5. **交付边界。** 先做隔离探针和人工验收记录，再决定是否调整 spec / ADR / 实现；本研究不授权读取用户内容、申请新增录屏权限、调用私有 API 或改变安装版。量化延迟时分列枚举耗时与焦点完成耗时；不以合成夹具结果替代真实 App 的兼容结论。

## 未知与复核触发

- **最大未知：** `AXWindows` 对其他普通 Space / 独立全屏 Space 的返回是否因 macOS 版本、Chrome 状态、权限、前台时序、显示器设置而变化；当前 Chrome 空列表观察不足以定位唯一原因。
- **清单不等于控制：** CG `optionAll` / SC 目录即使包含目标 ID，仍没有经本次 Apple 文档确认的通用公开 ID→AX 对象绑定；标题、几何、顺序、数字编号都不足以提供无歧义身份。
- **跨 Space 聚焦：** 对已经取得的 AX 对象执行公开动作，系统是否切到正确 Space / 全屏并稳定给它键盘焦点，需逐版本和目标 App 实测。`activeSpaceDidChangeNotification` 只能观测变化，不能证明变化由正确窗口引起。
- **分发与权限：** 公开 API 路线的辅助功能授权、SC 路线的录屏授权以及私有 SLS 路线的维护 / 分发后果各异。本稿没有用开源项目的非公开能力为当前无录屏、无私有 API 的产品范围背书。

复核触发：完成上述受控实测、目标 App / macOS 大版本改变，或发现可明确文档化的新公开窗口身份 / Space 控制 API。
