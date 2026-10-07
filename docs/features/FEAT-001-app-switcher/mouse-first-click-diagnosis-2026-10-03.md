# 鼠标首次点击失败：复现与定位

日期：2026-10-03。风险：medium，影响覆盖层取消与鼠标选择。范围：FEAT-001 AC-05 / AC-06，既有行为的缺陷修正，不新增产品能力。

## 用户现场与复现前置

用户录屏约 48 秒，鼠标选择微信时覆盖层消失但留在原全屏界面，重新唤出后第二次成功；键盘选择成功。录屏开头的成功之前，还有一次未录到的失败。用户随后补充：每轮先用红叉关闭目标窗口，不能一直让它保持打开。红叉关闭和黄色按钮最小化分别测试，不混称为退出应用。

真实安装版为 `/Applications/AppSwitcher.app` 0.5.3。工作区 VERSION 原已有 0.5.4 Chrome 候选改动，本次不修改版本、不覆盖该既有工作，也不替换正式安装包。

本机使用公开 AX 定位 AppSwitcher 自身按钮，用 CGEvent 发送实际鼠标按下/松开；以目标前台 PID 和正常尺寸屏幕内窗口同时出现判定成功，不把覆盖层消失或进程激活返回 true 当作通过。前置界面确认为 Codex 全屏窗口。每轮恢复目标、关闭或最小化、回到全屏界面、唤出、点击；只有失败才重新唤出再点一次。

初版自动化只给 E 事件附加 Command 标记，省略了修饰键本身的按下和松开，未复现。补齐 Command-down、E-down、E-up、Command-up 后捕获失败。这说明旧探针没有覆盖完整输入过程，不证明修饰键本身是产品根因。

## 实际结果

| 场景 | 未修正结果 | 修正后临时测试版 |
| --- | --- | --- |
| WorkBuddy 最小化，鼠标选择 | 安装版 3/3 首次失败、二次成功；带详细日志版再次 3/3 复现 | 5/5 首次成功 |
| Spotify 红叉关闭，鼠标选择 | 安装版 5 轮中 4 轮首次失败，失败后二次均成功；诊断版另 3 轮中 1 轮同样失败 | 5/5 首次成功 |
| WorkBuddy 最小化，键盘 W | 安装版 3/3 首次成功 | 最终无日志版 3/3 首次成功 |
| 微信红叉关闭 | 不完整修饰键序列下曾 3/3 成功，不能用来排除故障 | 未验收：测试中微信要求重新登录，立即停止账号相关操作 |

检测到外部手动点击导致前置条件不成立的运行返回 exit 2，不计入成功或缺陷次数。上表是本机有限样本，不是总体故障率。

## 确认的错误路径

详细日志捕获同一鼠标事件进入本地与全局监听：时间戳 `114716.159586333`、屏幕坐标 `(403, 439.5)`、来源 PID 均相同。本地监听确认 `event.window === panel`，全局监听又确认位置在面板内。相对顺序如下：

1. 本地 mouse-down 命中面板按钮，面板为 key window。
2. 约 2.2 ms 后全局 mouse-down 回调调用取消。
3. `OverlayController.dismiss` 调用 `OverlayPanel.hide`，清空映射并释放 hosting view。
4. 鼠标随后松开，但按钮已被销毁，`onActivate` / `provider.activate` 均未执行。
5. 第二次唤出并点击时未发生误取消，完整激活流程成功。

错误位于 `OverlayPanel.installEventMonitors` 的全局鼠标回调：旧实现只检查 `panel.isVisible` 就 `onCancel?(false)`，没有验证点击是否确实在面板外。不是已执行应用激活后微信或 Spotify 拒绝响应，也不需要给所有切换加延迟、重试或更改窗口枚举。

失败后 AppSwitcher 仍是活动应用，第二次 show 的 key/active 状态与第一次不同；这与二次成功的观察一致，但未宣称已解释系统底层为何产生重复分发。

[Apple 的事件监听文档](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/EventOverview/MonitoringEvents/MonitoringEvents.html)描述本地/全局范围互斥；本机实际观察到了上述相同事件，不能把文档预期当作取消按钮的充分条件。本修正直接兑现“外部点击才取消”的产品契约，不依赖该现象在所有系统上出现。

## 修正与回归

`handleGlobalMouseDown` 使用事件的位置转换到 AppKit 屏幕坐标后与面板 frame 比较。位置在面板内不取消，面板外仍取消；不使用回调稍后执行时的当前鼠标位置。[locationInWindow 文档](https://developer.apple.com/documentation/appkit/nsevent/locationinwindow)规定无关联窗口时是屏幕坐标；有窗口时通过窗口转换，避免自行按显示器高度翻转。

既有 `--verify-overlay-drag` 增加：实际按钮 mouse-down 后、mouse-up 前，将相同位置的全局事件送入生产处理入口，验证按钮仍只激活一次；另验证内部右键不取消、不激活，以及外部点击取消并能再次打开。旧逻辑实际返回 exit 1：

```text
FAIL overlay-drag: global echo of an inside click preserves exactly one button activation
```

加入位置判断后该测试和原有拖动、主题、键盘、设置、退出叉、关闭/重开及跨屏测试通过。带日志版真实验证中仍观察到重复分发，但变为忽略内部全局事件，随后正常触发按钮与目标激活，说明并非靠日志改变时序来隐藏故障。

实际执行入口（项目根）：

```sh
swift build --product AppSwitcherApp
.build/debug/AppSwitcherApp --verify-overlay-drag
swift run CoreTests
```

CoreTests 112/112 通过。真实桌面驱动保留在本机临时目录 `/tmp/appswitcher-click-repro.swift`，不是产品入口，也不随安装包分发；仅在明确授权操作对应已运行应用时使用。例如本次已执行：

```sh
env TARGET_BUNDLE=com.tencent.workbuddy.mac PREPARE=minimize swift /tmp/appswitcher-click-repro.swift mouse 3
env TARGET_BUNDLE=com.spotify.client TARGET_LABEL=Spotify PREPARE=close swift /tmp/appswitcher-click-repro.swift mouse 5
env TARGET_BUNDLE=com.tencent.workbuddy.mac PREPARE=minimize swift /tmp/appswitcher-click-repro.swift keyboard 3
```

## 清理与限制

临时 `MouseSwitchTrace` 及 Controller / Provider / Panel 的诊断日志均从源码移除；产品逻辑仅修改 Panel 的外部点击判断。进程标识和事件元数据仅写本机 `/tmp`，不记录窗口标题、聊天内容或全局按键内容，不上传用户录屏。真实测试会正常产生应用切换使用计数，不还原或覆盖用户统计。

最终无日志 Debug 测试版重新执行 WorkBuddy 最小化鼠标 3/3、Spotify 关闭窗口鼠标 3/3、WorkBuddy 最小化键盘 3/3，均首次成功。Debug / Release 构建通过，最终 Release 的 `--verify-overlay-drag` 为 45/45（含实际双屏移动）；去日志后 CoreTests 再次 112/112。`python3 .framework/scripts/check_framework.py --root .` 为 136 个 Markdown、0 错误/警告；`git diff --check` 通过。

临时测试进程已退出，诊断 App 与本轮临时截图移至废纸篓，正式 `/Applications/AppSwitcher.app` 0.5.3 已恢复运行（本次 PID 96238）。未安装修正版、未打新分发包、未 commit/push。快捷键、键位映射、外观配置测试前后的 SHA-256 完全一致。可复用的复现脚本和事件元数据仍留在明确的 `/tmp/appswitcher-*` 调试位置，不随产品分发。

微信原现场仍待登录恢复后的验证；不能用 WorkBuddy / Spotify 的通过宣称微信或所有应用已验收。本修正也不解决另一个 Chrome 跨 Space 窗口枚举问题。
