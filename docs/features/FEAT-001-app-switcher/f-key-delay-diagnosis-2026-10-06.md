# F 单键延迟诊断与源码修复

日期：2026-10-06（Asia/Shanghai）。关联 TKT-024、AC-01/09、TEST-026，风险 medium。以下保留最初源码候选阶段的证据；后续关闭手势与安装 0.6.1 见文末，不作为用户现场输入验收。

## 现场与范围

- Owner 报告运行 AppSwitcher 后，第一次 F 不显示，第二次出现两个 F；退出软件恢复正常。
- 只读核对安装为 `/Applications/AppSwitcher.app`，版本 0.6.0；`shortcuts.json` 为 keyCode 14 / modifiers 8（⌘E）、`sequenceEnabled: true`。本轮不改用户设置或安装。
- CUA 在新建 TextEdit 文稿通过合成按键输入 F，可以看到输入法组合中的 f；这一轮没有重现长时间滞留，不能冒称真实实体键 E2E 已复现。
- 为检查精确时序，给生产 `SequenceHotKey.handle` 注入时钟与回放出口，建立 `--verify-sequence-input`。所有 CGEvent 都仅在进程内作为测试值，未 post 到系统；不读取或记录日常键盘内容。
- 现有未提交 UI、原型及应用切换变更保留；当前源码基于 HEAD `320af18` 加工作区修改。没有改默认手势策略、版本号、图标、主题或应用激活代码。

## 红证据与原因

单命令：`.build/debug/AppSwitcherApp --verify-sequence-input`。

在只加入测试入口和注入点、尚未修复识别行为时，两次运行均 exit 1：

```text
OBSERVED sequence: after one F and 950ms, delivered keyDowns=0
FAIL sequence: one F is delivered without requiring a second physical key
OBSERVED sequence: after second F, delivered keyDowns=2
```

最小场景：空闲后 F 按下/松开，经过三个 310ms 的超时与回放重入，再按一次 F。F 首次暂扣后，300ms 超时将它送回 session tap；旧代码未区分自身回放，且这时已超过 120ms 空闲门槛，于是再次暂扣。每轮超时重复，第二次实体键才打破循环。

仅添加回放标记后，单键断言转绿，其他五项仍红。继续检查发现松开先于暂扣的按下放行、其他字母可能超越 session 回放、覆盖层暂停未即时取消计时器。独立复核又指出在途回放与松开/暂停竞争、停止后的松键归属残留、J 自动重复误触发；均增加用例并处理。

## 修复

- session 回放使用实例前缀与序号，识别前处理并退役，过期回声吞掉；回放不影响空闲计时或延长手势窗口。
- 暂存 F 按下及对应松开；回调内通过当前 tap proxy 在下一实体事件之前放行。已排队但未送达的回放同样前置排空，旧排队回声随后忽略。
- 覆盖层暂停取消未送达的按下/松开对，已送达按下仍补齐松开；成功手势消费对应释放和长按重复，新的面板 F/J 输入继续直通。
- 停止监听清理消费状态；已投递事件退出主动重放队列，仅保留 ID 以允许重启后的迟到回声通过一次，避免停用期间已送达的 F 被重复发送。只含 ID 的标记在回声被观察或进程结束时释放。F 自动重复不能重新 armed，J 自动重复不能完成手势。
- 维持既有 120ms / 300ms、tap-tap 与重叠 F/J、独立暂停原因和触发代次。开启 F→J 仍可能让空闲后的首个 F 等待约 300ms，这与本次无限滞留缺陷不同。关闭手势、保留 ⌘E 是消除该识别等待的方案，未擅自替用户关闭。

系统顺序依据：本机 SDK `CGEvent.h` 的 `CGEventTapPostEvent` 注释明确在回调返回事件之前投递，且只经过后续 taps；`CGEventPost` 则进入指定位置前的全部 taps。公开接口见 [Apple tapPostEvent](https://developer.apple.com/documentation/coregraphics/cgevent/tappostevent(_:))。本轮不保存 callback proxy 供计时器异步使用。

## 验证与边界

环境：Apple Silicon，macOS 26.6.2 / 25G83，Swift 6.3.3。

已执行：

| 命令 | 实际结果 |
| --- | --- |
| `swift build --product AppSwitcherApp` | Debug 构建通过 |
| `.build/debug/AppSwitcherApp --verify-sequence-input` | 33/33，exit 0 |
| `swift build -c release --product AppSwitcherApp` | Release 构建通过 |
| `.build/release/AppSwitcherApp --verify-sequence-input` | 33/33，exit 0 |
| `.build/release/AppSwitcherApp --verify-shortcuts` | 20 项通过，exit 0；非排他注册检测限制仍以 NOTE 保留 |
| `swift run CoreTests` | 112/112 |
| `git diff --check` | 通过 |
| `python3 .framework/scripts/check_framework.py --root .` | 149 个 Markdown，0 错误、0 警告 |

独立只读复核已完成，最终无本轮范围内的阻断问题；这不是独立人工或原生端到端验收。预防措施：今后的全局快捷键改动同时运行输入回放探针与注册探针，不能以注册成功或键码映射测试代替真实输入时序回归。

33 项输入断言包含真实 Dispatch 定时器，但 replay 出口和 tap proxy 下游仍为进程内夹具；手势成功路径验证的是吞键/释放语义，没有伪造 `tap != nil`，因此不宣称真正唤起应用。尚未验证实体键、多输入法、真实 tap 送达、权限撤销、焦点变化和完整系统兼容矩阵。

本轮没有新增全局日志、网络请求、权限或安装制品。既有 0.6.0 仍运行，源码修复不能当作本机运行版已经修好。

## 后续：Owner 明确关闭 F→J

2026-10-06，owner 在上述诊断后要求彻底关闭该手势。已备份本机 `shortcuts.json` 至 `backups/shortcuts-before-disable-fj-20261006.json`，仅将 `sequenceEnabled` 改为 `false`；keyCode 14 / modifiers 8（⌘E）保持不变。退出旧 PID 31220 后重新启动原安装的 0.6.0，新 PID 38605；重读配置仍为关闭，通过只读 `CGGetEventTapList` 确认该新进程启用的拦截式键盘 tap 数为 0。没有替换安装包，也未更改应用键位、皮肤或系统权限。CUA 定位设置窗口超时，因此不宣称已从设置界面目视验收或用实体键实测延迟；配置与运行态检查已完成。后续更新保留 owner 的 F→J 关闭选择，不擅自恢复默认或重新开启。

## 后续：0.6.1 本机安装

同日 owner 授权打包、清理旧包并安装最新版，现已从新 DMG 替换安装并启动 0.6.1，PID 42089。安装后 `--verify-sequence-input` 33/33 通过；⌘E、F→J 关闭、键位与墨金皮肤配置逐字节保留，启用的拦截式键盘 tap 为 0。旧安装及制品移到废纸篓。制品身份、实际验证与回退见[0.6.1 交付](local-input-fix-release-0.6.1.md)。实体键、真实 tap 送达和输入法完整矩阵未在本轮执行，留待现场体验。
