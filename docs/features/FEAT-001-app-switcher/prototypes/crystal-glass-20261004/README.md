---
owner_role: design-owner
status: in-review
last_reviewed: 2026-10-04
next_review_due: 2026-10-11
---

# 晶透玻璃：三款浏览器样稿

本轮依据用户提供的 7 张玻璃参考图，解释名称与材质方向，并提供 3 款浏览器 Demo。候选家族名为「晶透玻璃」；「厚体玻璃拟物」是本项目的描述性用语，不是标准设计分类，也不代表 Apple Liquid Glass 实现。参考图仅用于观察，不复制为页面素材。本轮不涉及原生安装、更新或应用与系统设置修改。

| 变体 | 名称与风格 | 桌面 / 手机截图 |
| --- | --- | --- |
| `ice` 冰透 | 抛光厚边、清晰锐利的高光，强调透亮的切面与厚度 | [桌面](previews/ice-desktop.jpg) / [手机](previews/ice-mobile.jpg) |
| `frost` 雾砂 | 漫射柔光、乳白厚片，减弱镜面反光 | [桌面](previews/frost-desktop.jpg) / [手机](previews/frost-mobile.jpg) |
| `amber` 琥珀 | 暖光集中在边缘，阅读面保持克制，不以暖色背景制造效果 | [桌面](previews/amber-desktop.jpg) / [手机](previews/amber-mobile.jpg) |

保留 QWERTY、真实应用的本地示例图标，以及中性灰 / 白 / 黑测试底色。厚边、高光、模糊与阴影均为 CSS 光学线索，没有真实光线追踪折射；文字和图标后不使用繁杂的裂纹或锤纹。

## 启动与依赖

在项目根目录运行；若 8766 已运行同一原型目录的服务，直接复用：

```sh
python3 -m http.server 8766 --bind 127.0.0.1 --directory docs/features/FEAT-001-app-switcher/prototypes
```

访问 [冰透](http://127.0.0.1:8766/crystal-glass-20261004/?material=ice)、[雾砂](http://127.0.0.1:8766/crystal-glass-20261004/?material=frost)、[琥珀](http://127.0.0.1:8766/crystal-glass-20261004/?material=amber)。顶部沿用分段选择器，切换同步 URL，刷新可恢复材质；键位映射及其余会话状态仅在内存中，刷新重置。

[index.html](index.html) 先加载 [旧原型共享布局](../smoked-glass-20261003/prototype.css)，再加载 [materials.css](materials.css)；[prototype.js](prototype.js) 使用旧目录 `../smoked-glass-20261003/assets/` 中的图标，Lucide 也从该目录加载。需保留两目录的相对位置。

## 布局与交互

普通桌面键帽高 136px、图标 60px；宽度至少 900px 且高度不超过 800px 时，键帽固定高 122px、图标 46px，面板头部 / 底部最小高度为 74px / 52px。手机只在键盘区域横向滚动。应用名保留 30px 高度、最多两行，完整名称可由标题提示及选中详情查看。

鼠标或字母键模拟激活，收起后可重新唤出；方向键继续用于选择应用，不承担材质切换，也不新增浮动控件。桌面指针拖拽或样稿设置可改键，移到已占用键时交换；触摸使用局部滚动及设置改键。预览选项提供 38 应用、长名称、空列表、失败与减少动态场景。

## 验证与未定稿边界

以下为主任务于 2026-10-04 提供的 CUA 与 QA 记录，文档整理未另行复跑：

- 三变体均检查 1280×720 与 390×844，上表链接为六张对应截图；页面无横向溢出、图片全部加载，图标与名称无重叠。
- 鼠标点击 W、字母 G 模拟激活、重新唤出，以及设置 W → Q、实际指针拖拽 W → Q 均已验证。
- 审阅认为三变体默认场景视觉已就绪，同时发现 38 应用场景在短桌面遮挡页面页脚。已将 `.dense .stage` 改为 `height: auto; min-height: calc(100svh - 116px)`，并将 `.dense .key-face` 内边距设为 `16px 5px 6px`、`.dense .app-name` 设为 `flex-shrink: 0`，保留完整两行。
- 修复后 DOM 复验：映射数量 38，面板底部 735px、页面页脚顶部 755px，名称高度均为 30px，图标与名称无重叠；见[琥珀 38 应用最终截图](previews/amber-dense-desktop.jpg)。
- 空列表与恢复、长名称两行区域、失败时保留面板并显示可重试状态均已检查；减少动态模式的动画为 `none`。
- `node --check docs/features/FEAT-001-app-switcher/prototypes/crystal-glass-20261004/prototype.js` 已通过。

Impeccable detector 已运行一次：报告旧基础样式的 `kbd` 对比度，浏览器实际背景已被本轮样式覆盖为 `rgba(255, 255, 255, 0.4)`；另有本轮有意采用的光学倒角 / 阴影提示。保留这些提示，不据此宣称完整 WCAG 合规。

框架检查 `python3 .framework/scripts/check_framework.py --root .` 在本 README 新增后通过：145 个 Markdown 文件、0 错误、0 警告；不代表原生应用测试或发布验证。`git diff --check` 及新增 HTML/CSS/JS 的 `git diff --no-index --check /dev/null <file>` 无空白错误。

独立审阅对三款默认材质的视觉给出可交付判断；密集布局修复的最终评分为 `ship`，1/1 问题解决，限于该截图/CSS 修复范围，未发现回归。纯黑背景的冰透截图见 [ice-black-ground.jpg](previews/ice-black-ground.jpg)，纯白切换也已验证；浏览器未捕获警告或错误。当前仍等待用户选择，不等同于原生皮肤获准发布。

名称、材质与尺寸仅记录本轮候选实现，尚未固化为全局设计规范；待 owner 选择变体后再决定集成，不进行整套设计系统或 DESIGN 品牌重写，也不作发布承诺。
