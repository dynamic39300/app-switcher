# AppSwitcher 皮肤候选 Demo

2026-10-03，状态：等待 owner 选择。风险 low。此目录是独立视觉原型，不是产品代码或可安装版本。用户明确要求先看方案、确认后再升级，当前 0.5.5 的源码、安装应用与个人设置均不由本轮修改。

## 预览与方案

直接在浏览器打开 [index.html](index.html)，无需服务或网络。五套使用相同的键盘布局、样例应用、字号与选中目标；当前石墨是配色近似对照，不是原生面板的逐像素复刻。[总览](previews/overview.png)可与各方案截图一起比较。

| 方案 | 方向 | 本次取舍 | 截图 |
| --- | --- | --- | --- |
| A 冰川白 | 冷白键帽、浅灰底、钴蓝焦点 | 最接近清晰的浅色原生工具，建议优先比较 | [A](previews/A-desktop.png) |
| B 雾松 | 雾绿底、近白键帽、松针绿焦点 | 更柔和的浅色个性方案，不宣称护眼 | [B](previews/B-desktop.png) |
| C 墨金 | 中性近黑、灰阶键帽、琥珀焦点 | 更明确的深色状态反差，建议与 A 成对比较 | [C](previews/C-desktop.png) |
| D 深潮 | 炭灰绿底、海盐绿焦点 | 深色但不使用现有烟晶的蓝色和侧栏布局 | [D](previews/D-desktop.png) |
| E 云霞 | 中性暖灰、近白键帽、玫瑰焦点 | 保留一点暖色个性，强调色只用于状态 | [E](previews/E-desktop.png) |

研究依据见[官方资料调研](../../skin-color-research-2026-10-03.md)。借鉴 [Raycast](https://manual.raycast.com/themes) 的语义分色与即时预览、[Alfred](https://www.alfredapp.com/help/appearance/) 的背景比较及颜色复用、AltTab 的选择边框，以及 Apple HIG / WCAG 的对比度和非颜色提示；具体色值是设计提案，不是竞品取色或效率实验结论。研究表格是起点，实际 Demo token 以 [prototype.js](prototype.js) 为准，其中 C 改为琥珀焦点而非研究稿的纯白焦点。

Impeccable 使用 colorize 流程。任务明确要求皮肤比较，因此保持结构相同，而不是机械套用通用 prototype 技能的“不同布局”要求。原生 App 没有可供挂载的网页路由，延续本项目既有 feature/prototypes 目录，不改官网页面。无持续动画、光晕或大面积渐变；首轮采用不透明表面，透明材质需单独验证桌面内容干扰。

## 交互边界

- 顶部色板、底部箭头或左右方向键更换方案；`?variant=A` 至 `E` 可重载。对照开关显示当前石墨的近似配色。
- 悬停、焦点、按压、字母 / Enter / Space 只更新模拟状态。空键不激活，选中描边与短线同时出现，不只依赖颜色。
- 图标可拖到另一键位，空键移动、占用键交换；只在内存中生效，重置或重载恢复。不会修改真实键位、启动或退出其他应用。
- 可查看普通、38 键、长名称、空列表和失败状态；切换浅 / 深桌面背景。手机仅作为预览页适配，键盘区域独立横向滚动，不代表 App 支持 iOS。
- 设置是只读样稿，示例 ⌘E 不是现场读取值。没有实现真实设置保存、退出应用叉、全局唤起、窗口切换或原生拖拽 API，避免视觉原型触发真实副作用。
- 原色图标由固定应用 bundle 的公开图标资源导出，不枚举运行应用或窗口。品牌图标来自项目现有位图。第三方商标及图标属于各自权利人，仅用于本机概念评审，不据此取得公开分发授权。

## 检查与复现

`verify.cjs` 使用本机已有 Playwright 和隔离无头 Chrome，不启动或自动操作已安装 AppSwitcher；浏览器版本 154.0.8037.95。命令从仓库根执行：

```sh
env NODE_PATH=/Users/wangxinlei/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules /Users/wangxinlei/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/bin/node docs/features/FEAT-001-app-switcher/prototypes/skin-gallery-20261003/verify.cjs
```

实际检查：五套候选及石墨对照共 6 套色对；五套各 390 / 900 / 1920 px 共 15 次布局检查；1440 px 截图；鼠标按压 / 松开、键盘、URL 重载、对照、只读设置、收起 / 恢复、内存拖拽 / 重置、四类特殊场景、减少动效通过，无页面脚本异常。小屏文字容器高度与边界检查通过。结果保存在 [verification.json](previews/verification.json)。

| 候选 | 检查文字色对最小值 | 焦点色 / 邻接底色最小值 |
| --- | --- | --- |
| A | 5.11:1 | 4.18:1 |
| B | 5.05:1 | 4.32:1 |
| C | 6.22:1 | 8.11:1 |
| D | 4.79:1 | 5.73:1 |
| E | 5.06:1 | 4.24:1 |

这是不透明 token 的 sRGB 数值检查，覆盖正文、次要文字、选中、悬停、空键及错误文字，不等同整页 WCAG 符合性。未做原生 SwiftUI 合成像素、VoiceOver、Safari、色觉模拟和真实跨屏验收，未运行 Swift 业务测试，因为本轮未改业务代码。

首轮问题保留：图标导出最初按英文 WeChat.app 路径失败，改为已核实的本机中文 bundle 路径；B/E 辅助文字在选中底色上分别为 4.48 / 4.46，已调深至表中结果；Impeccable 检出小屏“设计稿”文字低于 11px，已调为 11px，窄屏键名也不再缩小到 10px。截图检查发现窄键帽文字被挤压，改为固定文字区与可收缩图标区后复验；重设视口后的全页截图出现拼接异常，最终用独立新页面截图确认。没有删除断言或放宽通过阈值。

工具图标为随运行环境提供的 Lucide，离线文件及 ISC 许可保留于 assets；没有新增产品运行依赖。`export-icons.swift` 是可选的本机素材再生成工具，不属于 SwiftPM target。选择结果尚未确认，未创建探索提交、未更改版本号、未重新打包或安装。
