---
id: REL-001-INPUT-061
status: released
owner: "AppSwitcher 项目 owner"
upstream: [SPEC-001, DESIGN-001, TASKS-001]
---

# 0.6.1 本机输入修复交付

日期：2026-10-06，Asia/Shanghai。

## 授权与范围

Owner 明确要求打最新安装包、卸载旧安装、删除旧包并安装新包。交付当前原生功能与 [F 输入回放修复](f-key-delay-diagnosis-2026-10-06.md)，版本由 0.6.0 升为 0.6.1。保留已有应用级切换、鼠标首击修复及曜黑/银瓷/墨金；不集成暂停的纹彩或其他未批准的玻璃 Demo，不发布官网，不提交或推送 Git。

本机 F→J 已按 owner 前次指示关闭，本轮保持关闭；不改新用户默认策略。源码工作区已有未提交改动，未重置或清理。

## 制品身份

- 安装：`/Applications/AppSwitcher.app`，0.6.1，Release/local/arm64。
- 候选：`~/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.1-local-test-20261006.app`。
- DMG：`~/Downloads/AppSwitcher-0.6.1-local-test-20261006.dmg`。
- 签名：`AppSwitcher Dev` 本地自签名，未公证，仅本机测试分发。
- 源码基线：`320af1880b424c5a4f9c5d477512d71aed314ece` 加未提交变更，`workingTreeModified=true`。
- 源 SHA-256：`9b8ef7a97780bc970a8fdaca3731410e8a2433a6f70df19f4b4a1da90beeb12e`。
- DMG SHA-256：`ae85011bf93d90e7a573f43f7092220bd742debda554feaed1cd034ddde47722`。
- 已安装可执行文件 SHA-256：`a69b5e31724903e49b472bee6dee74669e9a976dd69b43ab688223c86edbf19e`。

源身份来自 bundle 内 `Contents/Resources/build-provenance.json`。构建环境沿用 macOS 26.6.2、Swift 6.3.3。

## 实际命令与结果

```sh
env APPSWITCHER_BUILD_KIND=local APPSWITCHER_CONFIGURATION=release APPSWITCHER_COMMERCE_MODE=local APPSWITCHER_OUTPUT='/Users/wangxinlei/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.1-local-test-20261006.app' bash scripts/build_app.sh
bash scripts/package_local_preview.sh '/Users/wangxinlei/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.1-local-test-20261006.app' '/Users/wangxinlei/Downloads/AppSwitcher-0.6.1-local-test-20261006.dmg'
```

| 检查 | 结果 |
| --- | --- |
| `swift run -c release CoreTests` | 112/112 |
| `python3 scripts/test_app_bundle.py` | 11/11 |
| 最终签名候选 `--verify-sequence-input` | 33/33 |
| 最终签名候选 `--verify-shortcuts` | 20 项断言通过；非排他注册检测限制仍以 NOTE 保留 |
| 最终签名候选 `--verify-appearance` | 52 项断言通过 |
| 构建与打包品牌校验 | 通过 |
| 候选、暂存安装、最终安装严格验签 | 通过 |
| `hdiutil verify` | 通过 |
| `diff -rq` 比较 DMG 内 bundle 与最终安装 | 完全一致 |
| `/Applications/AppSwitcher.app/Contents/MacOS/AppSwitcher --verify-sequence-input` | 安装后 33/33，exit 0 |
| 只读 `CGGetEventTapList` | PID 42089 启用的拦截式键盘 tap 为 0 |

输入探针仅进程内夹具，不向系统发送按键。上述检查不等于实体键输入、第三方应用切换或完整输入法验收。本轮未运行面板拖拽合成探针；CUA 启动新安装成功，但无障碍 UI 观察超时，因此不宣称安装后已目视验收面板。

## 安装、配置与清理

DMG 只读挂载于 `/Volumes/AppSwitcher 0.6.1 Preview`，使用 `ditto --norsrc --noextattr` 提取到 `/Applications/.AppSwitcher-0.6.1-installing.app` 并验签。针对已核实的旧 PID 38605 发送 SIGTERM，确认退出；旧应用移到废纸篓，再用 `mv -n` 将暂存 bundle 放到正式路径。启动后新 PID 42089 的可执行路径为 `/Applications/AppSwitcher.app/Contents/MacOS/AppSwitcher`。镜像随后成功卸载。

安装前配置备份位于 `~/Library/Application Support/AppSwitcher/backups/0.6.1-before-install-20261006/`，包含 shortcuts、key-mapping、appearance、usage JSON。以下前后 SHA-256 完全一致：

| 文件 | SHA-256 / 保留内容 |
| --- | --- |
| `shortcuts.json` | `0da959c0be19ecd8fdd64a2d549bf48c88d5c1acde31bc8e2828278066c83ea7`；⌘E，`sequenceEnabled=false` |
| `key-mapping.json` | `6502c89628dd280445a27564749eaf47cb45d2bd1c3ce29ef9da03c993201e6e` |
| `appearance.json` | `f6ab8ec2b4c7eba834e09033a4112d2a7df8624088e60b91550b4ab92475d20e`；`smoke`，墨金 |

通过系统 FileManager 废纸篓 API 移走以下旧项，未永久删除：

- 旧安装 0.6.0 → `~/.Trash/AppSwitcher.app 19-05-29-953.app`。
- 旧 DMG → `~/.Trash/AppSwitcher-0.6.0-local-test-20261004.dmg`。
- 旧构建候选 → `~/.Trash/AppSwitcher-0.6.0-local-test-20261003.app`。
- 本次打包临时目录 → `~/.Trash/AppSwitcher-local-dmg.zgLUBH`。

对系统/个人 Applications、Downloads、Desktop、BuildCandidates 及项目 build 做深度 2 的有限清点，相关安装制品仅余新安装、新候选、新 DMG。保留历史 backups、个人数据及开通向导；没有全磁盘扫描、清空废纸篓或修改 Keychain、权限和登录项。

## 回退与未测范围

需要回退时，先退出新版，将新版移至可恢复位置，再将上述废纸篓中的旧 0.6.0 安装放回 `/Applications/AppSwitcher.app`。配置格式兼容，保留当前 F→J 关闭选择即可；本轮未实际演练回退。

实体键连续输入、中文输入法、真实 tap 送达、权限撤销、完整系统兼容性及第三方应用切换仍待现场体验。运行态 tap 为 0 说明关闭配置生效，不作为输入延迟的测量值。该 DMG 未公证，不能作为已完成公网发布的声明。

## Owner 使用反馈

2026-10-06，owner 安装使用 0.6.1 后反馈“没问题，我验证过了，OK 的”。记录为当前配置（⌘E、F→J 关闭）的现场体验通过。未提供逐项操作记录，因此不将该反馈外推为开启 F→J 后的实体键时序、不同输入法或第三方应用完整矩阵验收。
