---
id: REL-001-REINSTALL-061
status: released
owner: "AppSwitcher 项目 owner"
upstream: [SPEC-001, REL-001-INPUT-061]
---

# 0.6.1 本机重新打包安装

2026-10-08，Asia/Shanghai。Owner 授权清理旧 AppSwitcher 安装及安装包，重新构建最新版并本机安装测试。仅处理 AppSwitcher，保留个人设置；未改源码、未发布官网、未提交或推送 Git。

## 制品与环境

- 本机实际旧安装为 0.5.3，本轮安装 0.6.1 到 `/Applications/AppSwitcher.app`。
- DMG：`/Users/eeo/Downloads/AppSwitcher-0.6.1-local-test-20261008.dmg`。
- Release/local/arm64，ad-hoc 签名，未公证，仅本地测试。
- macOS 26.6.2，Swift 6.3.3。
- commit：`839a9ef86ad1da24e72456548a7abe2165dae7b2`；provenance 报告 `workingTreeModified=true`，源 SHA-256 为 `9b8ef7a97780bc970a8fdaca3731410e8a2433a6f70df19f4b4a1da90beeb12e`。未重置工作区。
- DMG SHA-256：`c5f8de63ed855f5abc5448650db747082c76068f07468f2cef73157a12597ae5`。

## 实际执行与验证

首次构建失败：Swift 缓存引用原 `/Users/wangxinlei/…` 路径。执行 `swift package clean` 后重新构建成功。

```sh
env APPSWITCHER_BUILD_KIND=local APPSWITCHER_CONFIGURATION=release APPSWITCHER_COMMERCE_MODE=local APPSWITCHER_OUTPUT='/Users/eeo/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.1-local-test-20261008.app' bash scripts/build_app.sh
swift run -c release CoreTests
python3 scripts/test_app_bundle.py
bash scripts/package_local_preview.sh '/Users/eeo/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.6.1-local-test-20261008.app' '/Users/eeo/Downloads/AppSwitcher-0.6.1-local-test-20261008.dmg'
```

核心测试 112/112、打包测试 11/11、签名候选输入探针 33/33、外观断言 52 项通过。品牌检查、严格验签与 DMG 校验通过。DMG 只读挂载到 `/Volumes/AppSwitcher-install-20261008`，`ditto --norsrc --noextattr` 提取到暂存安装；旧 PID 56201 SIGTERM 后确认退出，替换到正式路径。DMG 与最终安装 `diff -rq` 一致，随后卸载镜像。

安装后输入探针 33/33，唯一正常安装进程 PID 44026；CUA 读取真实覆盖层成功，显示 11 个应用、墨金已选中。随后 Esc 操作的 UI 观察超时，因此不声明实际关闭/重新唤起验证通过。第三方应用切换、实体键时序与输入法测试待 owner 体验。

## 清理与恢复

系统 FileManager 废纸篓 API 移走旧安装、0.5.2/0.5.3 两份 DMG 和两份 BuildCandidates；本轮临时打包目录和候选也移入废纸篓，仅保留新正式安装与新 DMG。有限清点范围为系统/个人 Applications、Downloads、Desktop、AppSwitcher 数据目录和项目 build；不声称全磁盘扫描。未清空废纸篓。

配置备份：`/Users/eeo/Library/Application Support/AppSwitcher/backups/0.6.1-before-install-20261008/`。shortcuts、key-mapping、appearance 安装前后 SHA-256 一致，保持 ⌘E、F→J 关闭和墨金。usage 已备份，正常运行可更新。

需要回退时退出新版，将废纸篓中的旧 `AppSwitcher.app` 恢复到正式路径；未演练回退。权限、Keychain 与登录项未修改。
