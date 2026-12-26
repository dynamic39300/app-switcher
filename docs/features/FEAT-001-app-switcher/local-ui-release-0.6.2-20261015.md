---
id: REL-001-UI-062
status: released
owner: "AppSwitcher 项目 owner"
upstream: [SPEC-001, DESIGN-001, UI-001-CHROME-20261015]
---

# 0.6.2 本机 UI 收紧版交付

2026-10-15，Asia/Shanghai。Owner 明确授权打新版本、卸载旧版、安装并整体测试。版本0.6.1→0.6.2，包含透明随主题着色品牌标记、顶部标题与数量同行、底部选中应用与操作提示同行；错误信息可换行。正常布局约减少33pt，不改热键、键位与激活语义。未发布官网、未提交或推送Git；保留其他既有未提交与未跟踪文件。

## 制品身份

- 正式安装：`/Applications/AppSwitcher.app`，Release/local/arm64。
- 新DMG：`/Users/eeo/Downloads/AppSwitcher-0.6.2-local-test-20261015.dmg`。
- ad-hoc签名，未公证，仅本机测试。
- macOS27.0.1（26A434），Swift6.3.3；以本轮实机读取为准，与历史26.6.2记录不同。
- 基线commit：`839a9ef86ad1da24e72456548a7abe2165dae7b2`；`workingTreeModified=true`。
- 源SHA-256：`4b7daafee57f5fa54bec36b5a370a5f6a878a60905eef59341c9e92083b173dc`。
- DMG SHA-256：`f33935550bd6e2f0f1b0f4d660838885e79d05e94a5d3fd5f4c6a16963b250ab`。
- 最终安装可执行文件SHA-256：`7c602b86bae127128c3d442311562e340200029c28695b12ccaae5d866f61c42`。

## 实际命令与结果

```sh
env APPSWITCHER_BUILD_KIND=local APPSWITCHER_CONFIGURATION=release APPSWITCHER_COMMERCE_MODE=local APPSWITCHER_OUTPUT='/Users/eeo/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.2-local-test-20261015.app' bash scripts/build_app.sh
swift run -c release CoreTests
python3 scripts/test_app_bundle.py
bash scripts/package_local_preview.sh '/Users/eeo/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.2-local-test-20261015.app' '/Users/eeo/Downloads/AppSwitcher-0.6.2-local-test-20261015.dmg'
```

| 检查 | 实际结果与边界 |
| --- | --- |
| 核心规则Release | 112/112 |
| 打包边界 | 11/11 |
| 签名候选品牌 | 通过，真实Release资源路径 |
| 签名候选外观 | 52项断言通过 |
| 签名候选输入 | 33/33，进程内夹具，无系统输入发送 |
| 签名候选快捷键 | 20项断言通过及总结果PASS；系统非排他注册无法保证检出，保留NOTE |
| 候选/暂存/最终安装严格验签 | 通过 |
| DMG校验与安装一致性 | hdiutil verify通过；DMG与最终bundle diff -rq一致 |
| 最终安装输入探针 | 33/33，exit0 |
| 最终安装应用唤起 | 10/10，合成真实App/helper/多实例；不代表第三方完整兼容性 |
| 最终安装退出请求 | 5项断言通过，只控制探针夹具，不退出用户应用 |
| 最终安装面板交互 | 前六项几何与收纳通过，随后工具栏无障碍标签读取断言失败，exit1；不声明完整通过 |
| 独立只读代码审阅 | 未见阻止本地测试包安装的确定缺陷；见下方限制 |

构建与合成App探针产生系统 `sandbox_extension_issue_file_to_process … Operation not permitted` 诊断，对应命令与行为断言仍成功；未修改系统防护。hdiutil报告命令废弃提示，但镜像挂载/卸载成功。

前次Debug与旧0.6.1也复现面板标签探针同一失败，原证据见[布局记录](overlay-chrome-refinement-2026-10-15.md)。本轮未改变探针标准来掩盖失败。安装后CUA按路径多次读取、按名称读取均在5秒左右超时；按bundleID读取曾发现候选副本歧义，清理候选后路径读取仍超时。无法取得真实面板截图或可靠执行实体键/鼠标走查，保留现场测试缺口，不由进程存活代替关键路径验收。

最终安装以 `open /Applications/AppSwitcher.app --args --show-switcher` 启动，正常运行PID63062。最终Release安装的合成预览输出至 `build/previews/0.6.2-installed/`，成功生成63张，只含合成应用。目视抽查银瓷/曜黑常态与墨金窄屏长反馈，透明品牌位、单行底部及长反馈换行正常。安装目录、Downloads与AppSwitcher数据目录等有限范围最终仅剩新正式安装和新DMG。文档/框架153个Markdown零错误/零警告，git diff --check通过。

## 安装、配置与清理

安装前备份：`/Users/eeo/Library/Application Support/AppSwitcher/backups/0.6.2-before-install-20261015/`，含shortcuts、key-mapping、appearance、usage。shortcuts、key-mapping、appearance替换前后SHA-256一致，保留⌘E、F→J关闭和银瓷；usage正常运行会变化。

DMG只读挂载到 `/Volumes/AppSwitcher-install-20261015`，`ditto --norsrc --noextattr`提取到 `/Applications/.AppSwitcher-0.6.2-installing.app` 并验签。对核实的旧PID1633发送SIGTERM并确认退出；旧安装移入废纸篓，新bundle用mv -n进入正式路径，逐文件核对后卸载镜像。

系统FileManager废纸篓API移走：

- 旧安装→`/Users/eeo/.Trash/AppSwitcher.app 09-41-34-401.app`。
- 旧DMG→`/Users/eeo/.Trash/AppSwitcher-0.6.1-local-test-20261008.dmg`。
- 本轮构建候选与DMG暂存目录也移入废纸篓，减少同bundleID副本歧义。

有限清点系统/个人Applications、Downloads、Desktop、AppSwitcher数据目录和项目build；目标是只保留新活动安装与新DMG，不宣称全磁盘扫描。个人数据、Keychain、系统权限和登录项未改，未清空废纸篓。

回退：退出新版，将当前bundle移到可恢复位置，将上述废纸篓旧0.6.1恢复到 `/Applications/AppSwitcher.app`，核对版本并启动；配置无需迁移。本轮未演练回退。

## 现场待测与限制

Owner按⌘E检查透明Logo、单行顶部/底部，依次切换曜黑/银瓷/墨金（⌘1/2/3），方向键选择+Enter切换、Esc收起后再次唤出、鼠标首次点按目标、空白区拖动和设置打开。测试后可恢复银瓷；关闭F→J配置保持。

比760pt更窄的视口、完整VoiceOver、实体键输入法、跨屏/Space/全屏和≤150ms延迟未在本轮验证。28pt品牌标记使用18/36px源模板，放大可能略软。上述限制不等于已发现实际操作失败；现场反馈与自动隔离检查分别记录。

## Owner 现场验收反馈

2026-10-15，owner针对“透明Logo和单行底部是否符合预期，方向键、Enter、Esc及鼠标切换是否正常”明确反馈：“显示和操作都正常”。记录为0.6.2上述版式与常用操作现场体验通过。该反馈不提供逐项操作记录，不外推为跨屏、Space、所有主题、拖动、设置、输入法或完整VoiceOver矩阵通过，也不改变自动交互探针与CUA的失败记录。
