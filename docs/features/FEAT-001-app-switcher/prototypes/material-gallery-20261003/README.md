# 材质样稿：美观、方便

日期：2026-10-03。状态：独立低风险视觉原型，待 owner 选择；不是新安装版，也不是原生渲染验收。

## 本轮决策

owner 指出上一轮只是颜色替换，并提供 Raycast 风格的半透明桌面面板参考。此次保持 QWERTY 布局、应用识别信息和操作路径，探索透光、反光、边缘与按压层次。核心竞争力已记入 [PROJECT.md](../../../../../PROJECT.md)：美观第一、方便第二，视觉效果不能阻塞输入或增加切换步骤。

| 方案 | 材质差异 | 建议用途 |
| --- | --- | --- |
| A 曜石玻璃 | 背景模糊透入、烟黑薄玻璃键面、细高光 | 最接近本轮参考，建议作为优先评审方向 |
| B 钛银缎面 | 中灰半透明底、缎面亮暗过渡、金属倒角 | 中性银灰备选 |
| C 月白陶瓷 | 高遮盖乳白底、微凸瓷面、柔软短投影 | 明亮白色备选 |
| D 墨金 | 近黑哑光、低饱和香槟金选中边缘 | 克制的深色个性款 |

材质名称是视觉意图，不意味着真实物理渲染。浏览器使用 CSS 背景模糊与合成；不是原生 Liquid Glass。先选方向，再评估 macOS 原生材质、系统设置兼容与性能。

## 体验入口与边界

直接打开 [index.html](index.html)，无需服务端。可切换四款材质、五种背景、壁纸位置和减少透明度。点击/字母键只模拟选中；拖拽只改变本页内存中的示例键位，重置可恢复。设置为只读，关闭后可重新打开预览。

- 数据为固定 12 个公开应用图标样例，不读取正在运行的应用、窗口、快捷键或个人配置。
- 场景含 38 键、长名称、空列表与模拟失败。没有网络加载业务，离线、登录、权限、超时和服务端状态不适用。
- 桌面是主评审场景；窄屏网页保留局部键盘横向滚动，不代表计划发布移动端 App。
- 旧键帽对照是 0.5.5 的浏览器近似，不是安装版截图。上一轮 [配色原型](../skin-gallery-20261003/index.html) 保留。
- 本轮没有修改 Swift 源码、版本号、安装包或用户设置；安装二进制 SHA-256 保持 `71332c7bef2a545bf232c6435d70ebbe2cf4144614df92f2f0721e61b6a89e0b`。

## 参考与资产

- [Raycast Themes](https://manual.raycast.com/themes)：背景、正文和辅助色分工，以及实时预览。外观判断来自 owner 附图；不声称获知 Raycast 的内部材质实现。
- [Apple NSVisualEffectView](https://developer.apple.com/documentation/appkit/nsvisualeffectview)：原生材质包含透明与背景模糊；behind-window blending 可混合窗口后方内容。文档明确材质还受系统设置影响，不能仅按表面颜色挑选。这是后续原生实现依据，并非本轮已集成。
- `assets/silver.jpg` 与 `assets/landscape.jpg` 分别从本机 `/System/Library/Desktop Pictures/iMac Silver.heic`、`Sonoma.heic` 用 `sips` 转出，最大边 1800 像素。
- `assets/graphite.jpg` 来自 `/System/Library/Desktop Pictures/.thumbnails/Pro Black.heic`，仅 356 像素缩略图，作为深色背景对照，不作为清晰度样本。
- 系统壁纸仅用于本机设计评审，未取得对外再分发授权；公开网站、安装包与宣传素材不得直接携带。图标、Lucide 与许可证复用上一轮 `assets`。
- 本轮尝试生成壁纸时图像服务连接失败，没有生成图片，改用上述本机资产；未改变系统桌面壁纸。

## 检查与剩余工作

自动检查使用本机 Chrome 154.0.8037.95、Playwright 和 pngjs；结果见 [verification.json](previews/verification.json)，总览见 [overview.png](previews/overview.png)。检查覆盖 4 材质 × 5 背景的合成后文字采样、390/900/1920 像素布局、鼠标按压/释放、字母与方向键、URL 恢复、拖拽/重置、空/失败/长名/38 键、减少动效及减少透明度。

对比度是隐藏字形但保持背景与布局后，在文字区域抽样合成像素测量，不是只算不透明色值；仍不是完整 WCAG、屏幕阅读器或原生可访问性验收。

首次不透明度测试使用整块截图内部逐像素相等，遇到 2/255 的像素差，未据此宣称整幅位图不变。替代检查明确限定为空键平坦中心（排除文字栅格化和圆角），同时核对关闭 backdrop-filter；完整文字显示另由截图检查。

随后发现 B 在深色/彩色壁纸下辅助文字最小采样对比度为 3.48:1，首次失败保留于 [verification-before-contrast-fix.json](previews/verification-before-contrast-fix.json)。辅助文字从 `#374550` 加深为 `#25313C`，不降低 4.5:1 检查标准。

最终确认：验证脚本 exit 0；20 组背景检查、12 组视口检查与上述交互全部通过。四款最低文字采样对比度分别为 A 4.57:1、B 4.68:1、C 4.56:1、D 6.84:1。已目视检查总览与窄屏截图；原型 JS 语法及 `git diff --check` 通过；框架检查 141 个 Markdown，0 错误、0 警告。未用这些结果替代 owner 的审美和实际软件验收。

Impeccable 检测报告字体层级 16/16/16；实际加载的共用 CSS 经浏览器计算为正文 14px、H1 24px、H2 18px，故记录为静态导入解析误报，没有关闭规则。此前窄屏重置按钮换行已修正。

```sh
env NODE_PATH=/Users/wangxinlei/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules /Users/wangxinlei/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/bin/node docs/features/FEAT-001-app-switcher/prototypes/material-gallery-20261003/verify.cjs
python3 .framework/scripts/check_framework.py --root .
git diff --check
```

未执行 Swift 业务回归，因为本轮没有原生业务改动。真实切换成功率、首次唤出延迟、跨显示器/全屏表现与原生材质性能不由此原型证明。后续仍需 owner 选择，再按真实软件流程集成和验收。

## Pinterest 参考补充（待转为新 Demo）

状态更新：owner 随后反馈“选用的例子并不是特别理想”。下面三张保留为已查看的研究记录，不作为已认可的选材或待自动实施的方案；此前四款材质的调整建议同样未获确认。

2026-10-03 owner 完成登录后，实际浏览[形式感 质感贴图](https://www.pinterest.com/eagle6455/%E5%BD%A2%E5%BC%8F%E6%84%9F-%E8%B4%A8%E6%84%9F%E8%B4%B4%E5%9B%BE/)的前数屏，涵盖金属、颗粒黑面、石纹、织物和浅色凹凸纹，并打开以下三张详情观察。不是对全部 975 张收藏的完整调研；以下材质描述是图像的视觉判断，不是材料成分鉴定。

| 已观察参考 | 图像证据 | 对 AppSwitcher 的设计推论 |
| --- | --- | --- |
| [银色拉丝](https://www.pinterest.com/pin/224194887694022451/) | 同方向细纹有粗细与明暗差异，宽缓亮区与细纹同时存在 | 银灰款采用低对比方向纹理和宽缓反光；不把等距条纹当拉丝，不让细线穿过文字 |
| [黑色细颗粒](https://www.pinterest.com/pin/224194887694006263/) | 整体接近黑色，颗粒大小、亮暗并不完全一致，下部更暗 | 黑色或墨金的背板可借鉴细喷砂感；图标承载面保持安静，避免整片均匀噪点或粗岩石贴图 |
| [浅色凹凸纹](https://www.pinterest.com/pin/224194887694005684/) | 重复圆弧的亮面和暗面有一致方向，阴影体现形状 | 白色款借用连续曲面受光与接触阴影，形成瓷面键帽厚度；不复制整面沟槽 |

四款调整建议：A 保留烟黑透光，仅在不干扰识别的边框/背板局部探索微颗粒；B 加强缎面方向性；C 强调键帽曲面而非增加花纹；D 使用细哑黑底与少量香槟金切边。墨金配色来自 owner 的既有偏好，不声称上述收藏样本含对应金色参考。

取舍：粗石纹、大理石裂纹、强织物网格及深沟槽虽有表现力，但会在小键位上争夺注意力，暂不直接采用。所有主题保持同一布局、图标尺度、选中语义和操作路径；只对悬停/按压提供短反馈，不增加持续闪光、鼠标跟随反光或等待动画的步骤。

仅借鉴视觉规律，不下载或把 Pinterest 原图打入产品，原图授权尚未核验。本次只新增研究记录；上述建议尚未写入现有 Demo 或安装版，先前测试结果不代表这些待实现效果已通过验收。

### 重新选例的建议

继续抽样看到了折面、穿孔、建筑曲面等完整形态，仍未将其确定为适合切换器的主参考。当前工作假设是：单独纹理不足以展示 owner 要的整体精致感；这只是设计判断，不是替 owner 确认其不满意的原因。

建议以 owner 原始 Raycast 附图为主参考，并以 [Apple 官方 macOS Tahoe 控制中心图](https://www.apple.com.cn/newsroom/2025/06/macos-tahoe-26-makes-the-mac-more-capable-and-productive-than-ever/)观察透明表面、边缘高光和内容层级，不照搬它的透明度或控件排布。Pinterest 降为局部光影辅助。下一步候选是先单独精修一款烟黑玻璃，再扩展配色；这是待讨论建议，尚未制作新稿或变更安装版。
