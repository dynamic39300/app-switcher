---
id: REL-001-MATERIALS-060
status: released
owner: "AppSwitcher 项目 owner"
upstream: [SPEC-001, DESIGN-001, TASKS-001]
---

# 0.6.0 原生材质交付

## 授权与范围

2026-10-03 owner 认可曜黑、银瓷、墨金设计原型，要求接入源码、打新包、卸载旧版、删除旧包、安装新版。本轮仅本机 local 交付，不发布官网，不提交或推送 Git。使用 Impeccable 的材质与可用性检查原则，SwiftUI / AppKit 原生实现，不嵌网页、不新增依赖。源码工作区已有未提交变更，保留在现有修复基线上。

统一键盘几何与底部详情，取消旧主题专属侧栏/顶部详情；原生设置、引导、退出应用、键盘与拖拽能力保留。默认旧 graphite 配置显示曜黑，porcelain 显示银瓷，smoke 显示墨金；存储值不变、读取不重写，支持回退旧版。快捷键与应用映射不迁移。

## 首轮检查

- `swift build` 通过；`swift run CoreTests` 112/112 通过。
- 原生 `--render-preview build/previews/0.6.0-materials` 生成三款各 20 个场景，共 60 张。不读取用户窗口或屏幕内容。
- 外观探针首轮发现银瓷空键字色 `#4D606C` 对最暗面板端点为 4.03:1，低于 4.5:1。已加深为 `#45555F`，未降低断言阈值。
- 目视发现空键让部分行被撑开，增加统一的键位外框，确保有图标与空键同宽、每排居中。

## 最终验证与安装

2026-10-04 00:38 后（Asia/Shanghai）已从新 DMG 安装到 `/Applications/AppSwitcher.app` 并启动，PID 36529，单实例。启动日志确认 0.6.0、辅助功能权限有效、组合快捷键注册成功及 F→J 启用。安装内容与 DMG 内 bundle 经 `diff -rq` 核对一致，严格验签通过，挂载卷随后退出。当前原生自动化报告 Mac 已锁定，已请求 owner 手动解锁；安装后的真实唤出、鼠标切换及键位拖拽尚未现场复验，不能用进程存活或合成结果代替。

| 检查 | 实际结果 |
| --- | --- |
| `swift run -c release CoreTests` | 112/112 通过 |
| `python3 scripts/test_app_bundle.py` | 11/11 通过 |
| 最终签名候选 `--verify-appearance` | 52/52 通过，含旧配置读取不重写、损坏与写入失败、材料色端点对比度及布局比例 |
| 最终签名候选 `--verify-overlay-drag` | 51/51 通过，含首击 global echo、按钮/退出叉、键盘、三款实际键框一致、设置、面板拖动及双屏 |
| 最终签名候选 `--verify-shortcuts` | 20 项断言及汇总通过；非排他快捷键冲突的既有检测限制未改变 |
| 最终签名候选 `--render-preview build/previews/0.6.0-final` | 60 张原生合成预览，四张总览及代表性全尺寸检查；修正后的空键排列居中，无发现文字重叠；短屏滚动区按设计裁切 |
| `scripts/package_local_preview.sh` / `hdiutil verify` | DMG 创建、品牌校验、签名及镜像校验通过 |
| `python3 .framework/scripts/check_framework.py --root .` / `git diff --check` | 144 个 Markdown，0 错误、0 警告；差异空白检查通过 |

上述日志与安装数据保存在忽略目录 `build/verification/0.6.0/`；预览在 `build/previews/0.6.0-final/`。最小已检查色端点对比度 4.75:1，不等于完整像素/VoiceOver/WCAG 验收。原生实现按 Impeccable 原则检查，不把面向 HTML/CSS 的 detect 结果用于 SwiftUI。

## 制品身份

- 版本：0.6.0，macOS 26.6.2、Swift 6.3.3、Release/local/arm64。
- 源码：`320af1880b424c5a4f9c5d477512d71aed314ece` 加当前未提交变更，`workingTreeModified=true`。
- 源摘要：`0abb741cf55b1963369c10460ae39b27e1871055c6de9b030e33a91f5982e498`，见 bundle 内 `Contents/Resources/build-provenance.json`。
- 已验候选：`~/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.0-local-test-20261003.app`，构建于 10-03 23:23；安装跨日完成。
- 新 DMG：`~/Downloads/AppSwitcher-0.6.0-local-test-20261004.dmg`。
- DMG SHA-256：`75ca95b73ea539eca909b8f5c107d9e0be5b2ba79352dc3a634ef17335df5d89`。
- 已安装可执行文件 SHA-256：`427dbcad3007e23791044ff440b45fe7711681197ecc2f86cf9094c11e1a9f36`。
- 签名：`AppSwitcher Dev` 本地自签名，未公证，不是官网下载正式分发包。

实际构建命令使用 `APPSWITCHER_BUILD_KIND=local APPSWITCHER_CONFIGURATION=release APPSWITCHER_COMMERCE_MODE=local APPSWITCHER_OUTPUT="$CANDIDATE" scripts/build_app.sh`；打包使用 `bash scripts/package_local_preview.sh "$CANDIDATE" "$DMG"`。候选及 DMG 路径如上，不覆盖已有输出。

## 清理、配置与回退

先把 DMG 中应用提取到 `/Applications/.AppSwitcher-0.6.0-installing.app` 验签，再针对已核对路径的旧进程 36086 发送 SIGTERM，并确认退出。使用系统 FileManager 废纸篓 API 移走旧应用、下载目录中 0.5.3/0.5.4/0.5.5 三个旧 DMG，以及 BuildCandidates 中三个对应旧应用副本，共 7 项；不是永久删除。两个仍挂载的 0.5.3 安装卷已退出。最终重命名暂存 bundle 为 `/Applications/AppSwitcher.app`，未叠加复制到旧 bundle。

旧 0.5.5 安装位于 `~/.Trash/AppSwitcher.app 00-38-05-613.app`，其他逐项位置见 `build/verification/0.6.0/removed-packages.json`。查验 Applications、个人 Applications、Downloads、Desktop、BuildCandidates 和项目 build 的直接制品位置，现只余新安装、新 DMG 与新候选；不将该有限扫描声称为全磁盘扫描。保留既有 backups 和个人数据，未改 Keychain、登录项或系统权限。

- `shortcuts.json` SHA-256 前后均为 `117e3fb6f27536e27519cae6224652f0eb4d3f5474dee66b0b65783ceb8d2054`，仍为 ⌘E，F→J 开启。
- `key-mapping.json` 前后均为 `3c56bb952676b9c0de27a2a1140296c06b169e94cc530df048fa65a5034cbea5`。
- `appearance.json` 仍为 version 1、graphite（曜黑）。JSON 键顺序由 version/style 变为 style/version，哈希从 `7a3f6316904fd498e8b16dbc676533e922e7454a367b67aef1904cbc8eab76cc` 变为 `8ade18b84bc66ea2f11d617d1b9f09bcd59a025ebe53bd7b36f7ba42bb9cb0bc`；语义一致，不声称该文件逐字节未变。

回退方式：退出新版，将其移至可恢复位置，再将上述废纸篓中的 0.5.5 放回 `/Applications/AppSwitcher.app` 并启动。配置格式兼容，不删除配置即可回退。本轮未实际执行回退。

## 限制

合成窗口不等于第三方应用、全屏 / 多桌面完整兼容验收。没有改激活路径，不扩张此前切换能力承诺。完整 VoiceOver、放大显示、旧系统兼容与 150ms 性能目标未在本轮验证；自审不代替独立发布审阅。
