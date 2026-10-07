---
owner_role: design-owner
status: in-review
last_reviewed: 2026-10-04
next_review_due: 2026-10-11
---

# 雾彩玻璃交互样稿

## 范围与权威

Owner 已确认 `assets/approved-material.png` 的材质方向，尚未确认本页的实际界面实现。本目录独立于此前被否定的 glass-body 三款原型；不修改原生 Swift、安装版 0.6.0、系统设置或用户键位。

- 模式：Operate。保持应用级切换、稳定 QWERTY、鼠标与键盘选择、拖拽改键。
- 视觉契约：平整磨砂面、近直角、厚切侧壁、藏在玻璃内部的柔和颜色。无鼓包、镀铬、炫光、壁纸。
- 雾彩 / 冷雾 / 素白是同一种材质的配色，不是三个新造型。
- 这是静态材质贴图与 CSS 侧壁的交互模拟，不是实时折射；斜视材质样片转为正视操作面板，不承诺照片级等同。
- 真实彩色应用图标和深色名称置于表面，优先保证识别。空键更弱，不与可用应用争夺注意。
- 窄屏保持桌面键盘形状、局部横向滚动；不是移动端产品。文字过长两行截断，完整名称在 title、辅助标签和选中详情可读。

## 运行

入口：[index.html](index.html)，可直接用浏览器打开。现有预览服务也提供 `http://127.0.0.1:8766/mist-glass-20261004/`。

复用相邻 `smoked-glass-20261003/prototype.css`、应用图标与本地 Lucide；交互脚本从 `glass-body-20261004` 快照复制，材质路径及按应用身份分配的色调在本目录修改。没有新第三方依赖或外部网络请求。

## 实际验证

2026-10-04，Codex 内置浏览器：

- CSS 1280×800 桌面和 390×844 窄屏检查；窄屏截图按浏览器实际输出保存，键盘有局部横向滚动，无整页横向溢出。
- 鼠标首次点击 W：模拟微信切换成功；重新唤出后键盘 G：模拟 Chrome 切换成功。
- 鼠标 W → Q 拖拽：微信移动至 Q，W 变为空键，面板保持打开；改键表单也通过。
- 38 个应用渲染完整，图标与名称边界无重叠。
- 空列表有恢复入口；模拟切换失败保留面板并显示可重试消息。
- 配色按钮和材质特写选择更新正确；图片全部加载，控制台无 warning/error。
- `node --check .../prototype.js` 通过。
- `python3 .framework/scripts/check_framework.py --root .`：147 个 Markdown，0 错误、0 警告；不是业务测试。
- 独立 finish reviewer 审阅源码及三张截图，结论为可交 owner 评审，无实质阻塞；记录纹理比斜视材质图更明显、立体感较弱，以及未独立重跑交互的限制。不等同于 owner 已接受 UI。
- Impeccable detector 已执行：kbd 对比度告警引用旧基础样式的深色背景，实际覆盖为浅色半透明背景；面板无上 padding 由固定高度 header 提供间距；边框/阴影提示属于明确要求的玻璃切边。未据此宣称完整 WCAG 合规。

截图：[桌面](previews/desktop.png)、[窄屏](previews/mobile.png)、[特写](previews/closeup.png)。未执行原生构建、真实系统应用切换或安装。

## 生成资产

工具：内置 image_gen，非 CLI。`assets/approved-material.png` 是上一轮 owner 确认的材质样片，生成源 `exec-6ba7a226-d13f-499e-9efd-f315d18c3a0e.png`。本轮 `assets/frost.png` 从该样片派生，源 `exec-676ddb0f-48a6-421e-b3e4-d8a13e36f2fc.png`。两者均保存于本目录，不依赖全局生成缓存。

本轮完整提示词：

> Create a production texture asset from the approved attached material photograph. ONE square image, orthographic straight top-down view of ONLY the planar top surface of the apricot-orange frosted glass slab. The face fills all image pixels edge to edge: no surrounding ground, no sidewall, no perspective, no margin, no typography, no letter A. Material must match reference exactly: flat satin sandblasted glass, very fine subtle photographic frost, milky translucent white near outer edges, a softly buried diffuse pale apricot-orange region extending through the center and lower middle. Cloudy depth and real fine texture; not a smooth vector gradient. Keep the coloration pale and airy enough for dark UI text overlay. Frost scatters softly through entire face. No border or frame, no bevel, no glossy reflections, no curved top, no chrome, no bright white stroke, no glow or sparkle. This is a flat UV surface map to be placed on straight-edged buttons; their thickness will be supplied separately by the UI. Single uniform material field only, no object scene.
