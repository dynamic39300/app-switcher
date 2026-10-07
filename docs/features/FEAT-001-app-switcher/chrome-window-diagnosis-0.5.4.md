---
id: REL-001-CHROME-054
status: in-review
owner: "AppSwitcher 项目 owner（待填姓名）"
upstream: [SPEC-001, ADR-0001]
---

# Chrome 全屏窗口诊断与 0.5.4 候选

2026-10-02 owner 报告两个 Chrome 窗口在窗口模式中没有分别显示，随后确认两个窗口均全屏，位于不同桌面。该用户场景尚未解决；不得将下面的辅助条过滤修复描述为跨 Space 修复。已安装 `/Applications/AppSwitcher.app` 仍为 0.5.3，未替换。

## 现场证据与边界

- 0.5.3 真实窗口模式将 Chrome 显示为单一应用入口；安装版辅助功能权限有效，既有隔离窗口探针通过。
- 临时诊断调用同一个 `RunningAppsProvider.windowCandidates`，仅输出数量、能力布尔值、AX 错误码和几何，不保存实际窗口标题。
- 跨桌面现场出现 `AXWindows` 查询成功但数量为 0。切到两个独立普通 Chrome 测试窗口所在桌面后，同一探针返回 2 个独立可控窗口，全应用扫描也返回 2 个。其他桌面/全屏空间不承诺完整枚举；没有主动逐桌面探测或私有 API 绕过。
- 另一次现场枚举为 4 个 AX 对象：一个标准内容窗口，以及三个无标题、`AXUnknown`、主窗口属性不可写的条状对象，高度分别为 33、41、81 pt。旧逻辑被这些辅助条触发整应用回退，这是独立的可复现缺陷。
- 调查期间查阅 Chromium 的 [Mac application 实现](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/chrome/browser/chrome_browser_application_mac.mm)，但最终补丁不添加或切换 Chromium 的辅助功能扩展属性。初期“缺少初始化”的假设未作为修复提交。

## 候选修改

仅过滤同时满足空白标题、`AXSubrole=AXUnknown`、`AXMain` 查询成功且不可写的辅助对象。标准无标题内容窗口、有标题未知窗口、查询失败仍遵循原保守回退。扫描结束再次检查取消与时间预算。无配置迁移，不修改应用模式和窗口激活身份规则。

`WindowSwitchingProbe` 的父进程增加与现场相同的空白非主辅助条，并验证两个标准窗口仍可展开；辅助条改成有标题时必须回退。保留重名、无标题、最小化、过期身份、关闭目标与真实焦点回归。

## 验证与制品

- 基线提交 `320af1880b424c5a4f9c5d477512d71aed314ece` 加本轮未提交修改；候选 0.5.4、Release/local、arm64、本地自签名，未公证。
- 修复前新跨进程用例失败：`FAIL window-switching: 空白非主辅助条不阻止两个真实窗口展开`；修复后同一用例及最终候选完整 `--verify-window-switching` 通过。
- `swift run -c release CoreTests`：112/112。构建、品牌和严格签名检查通过；`git diff --check` 通过。
- 候选：`~/Library/Application Support/AppSwitcher/BuildCandidates/AppSwitcher-0.5.4-local.app`。
- DMG：`~/Downloads/AppSwitcher-0.5.4-local-test-20261002.dmg`，`hdiutil verify` 通过；SHA-256 `9ed83e6a44b6a69c27b416232296e280235d761dbd582014e3eb104f665cb64d`。
- 临时诊断入口和实现已从源码删除；没有提交或推送。真实跨全屏桌面多窗口仍待后续能力设计和验收，不能用此次合成通过结案。
