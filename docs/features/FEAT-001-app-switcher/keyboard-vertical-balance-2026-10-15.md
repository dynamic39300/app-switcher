---
id: UI-001-VERTICAL-20261015
status: in-review
owner: "AppSwitcher 项目 owner"
upstream: [SPEC-001, DESIGN-001, REL-001-UI-062]
---

# 键盘垂直位置与留白调整

2026-10-15，Asia/Shanghai。Owner使用0.6.2后反馈键盘模块偏上、上下间距不合适。本轮局部布局改进，保留透明Logo、同行顶部/底部、键帽比例和键义。

## 证据与选择

- 事实：0.6.2常态高度预算143pt准确，1232pt宽三行面板约577pt；键盘与顶栏、底部分隔线各隔12pt，整体包围框顶部70pt、底部约73pt，不能把普通状态解释为严重几何偏移。
- 推断：上方10键/中间9键/下方7键的错落形状和应用分布会加重视觉上的上重；需要光学留白调整，不把几何中心直接当观感结论。
- 明确实现问题：非滚动键盘达到1.27纵横比上限后没有占满viewport的居中frame，扩高容器余量会全留在下方。
- 选择：顶部间距12→32pt、底部12→20pt。正常面板约577→605pt，键帽尺寸保持；外框仍按屏幕可用范围限制，不无限增高。相对面板的键盘几何中心约下移6pt，实际观感待owner体验。
- 仅非滚动分支在viewport内垂直居中，短屏继续ScrollView与选中键自动滚入视野；不使用视觉offset，键帧、拖拽坐标和viewport保持同一坐标系。
- 高度预算以headerHeight、keyboardTopSpacing、keyboardBottomSpacing、footerHeight与panelPadding组合计算，避免实际间距和preferredSize漂移。

## 验收与边界

正常、窄短屏、38键、引导、长反馈以及新增1040×700扩高容器场景检查上下留白，所有主题沿用同一规则。修改范围限OverlayView、OverlayTheme、OverlayPreview与必要版本/交付文档；不改热键、切换、持久化或个人设置。独立只读审阅确认应把常态光学调整与额外空间居中分别判断。

## 0.6.3 本机交付

已按前轮打包、替换安装和本机测试授权，将0.6.3从新DMG安装到 `/Applications/AppSwitcher.app` 并启动。Release/local/arm64、ad-hoc签名未公证；未发布官网，未提交或推送Git。Owner对本轮间距的现场体验仍待反馈，不能沿用0.6.2的“显示和操作都正常”作为本轮验收。

制品身份：

- DMG：`/Users/eeo/Downloads/AppSwitcher-0.6.3-local-test-20261015.dmg`。
- 基线commit：`839a9ef86ad1da24e72456548a7abe2165dae7b2`，`workingTreeModified=true`。
- 源SHA-256：`4de3f2795165b33cebe23e887d4a9e24662fde5cd665eaba19e4ef2141abe5a9`。
- DMG SHA-256：`d4f0fbd356fddcbcac900c92ba6410723ccbb5d01b3e73611e626362acaeab59`。
- 安装后可执行文件SHA-256：`bd30a1a513fe7ff292886820911071fb123c6e8b320576e8eb1f4bf65909729d`。
- 实机macOS27.0.1（26A434）、Swift6.3.3。

实际构建及主要验证命令：

```sh
env APPSWITCHER_BUILD_KIND=local APPSWITCHER_CONFIGURATION=release APPSWITCHER_COMMERCE_MODE=local APPSWITCHER_OUTPUT='/Users/eeo/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.3-local-test-20261015.app' bash scripts/build_app.sh
bash scripts/package_local_preview.sh '/Users/eeo/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.3-local-test-20261015.app' '/Users/eeo/Downloads/AppSwitcher-0.6.3-local-test-20261015.dmg'
'/Applications/AppSwitcher.app/Contents/MacOS/AppSwitcher' --verify-overlay-drag
```

| 验证 | 本轮实际结果 |
| --- | --- |
| Debug和最终Release构建 | exit0；最终候选品牌资源通过 |
| 最终Release外观探针 | 52项通过 |
| 最终Release隔离输入 | 33项断言、0失败；未发送系统输入 |
| 最终安装面板交互 | 51项通过、exit0；含键位实际坐标与命中、鼠标点击、箭头/Enter、Esc、拖动、主题与设置入口 |
| 三主题合成渲染 | 最终Release生成69张，`build/previews/0.6.3-final/`；新增扩高容器和短屏末行选中样本 |
| 目视抽查 | 银瓷/曜黑常态、银瓷1040×700居中、曜黑760×430选中M完整显示、墨金长反馈及38键引导通过 |
| 签名与镜像 | 候选/暂存/最终安装严格验签通过；hdiutil verify通过，DMG与安装bundle逐文件一致 |
| 独立只读审阅 | 未见阻断问题，确认键帧与拖拽坐标同步；明确短屏更早滚动的取舍 |

0.6.2中工具栏无障碍标签读取失败的交互探针在本轮最终安装全部通过；记录观测结果，不推断此前失败已被某一行布局代码修复。上述51项是合成原生面板探针，不代表owner真实应用切换、跨Space/全屏或完整VoiceOver均已体验。核心规则和打包脚本未改，本轮没有重复0.6.2已通过的112项核心与11项打包边界检查。

初版预览常态尺寸越过旧604pt阈值后切换到ImageRenderer，出现材质发白；验证路径统一为离屏NSHostingView，以保持各尺寸可比，同时保留原生ScrollView和ProgressView。合成窗口不会显示到用户屏幕，所有候选均为样本；这项调整不改变用户面板配色。短屏增加留白后会更早滚动：760×430四行约9pt内容超出，1040×520四行带引导约5.7pt超出；选中M样本确认末行自动进入可视区域。

构建仍有系统 `sandbox_extension_issue_file_to_process … Operation not permitted` 提示，但品牌检查、构建和验签成功；未修改系统防护。hdiutil有废弃提示，镜像验证/挂载/卸载成功。

## 安装、配置与回退

安装前备份：`/Users/eeo/Library/Application Support/AppSwitcher/backups/0.6.3-before-install-20261015/`。shortcuts.json、appearance.json、key-mapping.json替换后SHA-256保持一致，仍为⌘E、F→J关闭、银瓷；usage正常运行可能变化。

启动后最终复核：shortcuts与appearance仍逐字节一致，应用bindings与备份语义一致；key-mapping的showsDragGuide在11:15:03由false变为true（当前进程11:14:41启动），其余字段一致。记录运行后的变化，不假定由安装产生，也不覆盖回退该偏好。

镜像只读挂载到 `/Volumes/AppSwitcher-install-063-20261015`，ditto提取到 `/Applications/.AppSwitcher-0.6.3-installing.app` 并验签。核实旧PID63062属于正式安装路径，SIGTERM后确认退出；旧安装和旧DMG由FileManager废纸篓API移走，再mv -n落位新安装，逐文件核对后卸载镜像。旧版可恢复位置：

- `/Users/eeo/.Trash/AppSwitcher.app 11-13-38-839.app`（0.6.2）。
- `/Users/eeo/.Trash/AppSwitcher-0.6.2-local-test-20261015.dmg`。

候选和DMG暂存目录也移入废纸篓，减少同bundleID副本。个人数据、Keychain、系统权限与登录项保持，未清空废纸篓。回退可退出0.6.3，将当前bundle移到可恢复位置，把以上0.6.2恢复至正式安装路径并核对版本后启动；本轮未演练回退。

以 `open /Applications/AppSwitcher.app --args --show-switcher` 启动，核实唯一正式路径进程PID7531、bundle版本0.6.3。有限清点系统/个人Applications、Downloads、Desktop、AppSwitcher数据目录与项目build，仅发现新正式安装和新DMG。文档/框架154个Markdown零错误/零警告，git diff --check通过。

待owner按⌘E体验本轮键盘的垂直位置与上下留白。低于760pt的宽度、完整VoiceOver、实体键输入法、第三方完整兼容性及≤150ms性能仍未在本轮验证。
