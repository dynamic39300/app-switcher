---
owner_role: design-owner
status: in-review
last_reviewed: 2026-10-04
next_review_due: 2026-10-11
---

# 整体玻璃键身：第二轮材质原型

用户否定了[上一轮晶透玻璃](../crystal-glass-20261004/README.md)仅在边缘装饰的效果。本轮将玻璃质感覆盖整个键身，供 owner 比较选择；保留已批准系统的 QWERTY 键义、应用级选择、独立文字与图标、固定命中区和安静空键。测试底色仅为中性灰、白、黑，不使用壁纸。

| 材质 | 整体质感 | 预览 |
| --- | --- | --- |
| `lens` 水晶软玻璃 | 弧面光泽、圆润肩部、贯穿正面的反光与内部透色 | [桌面](previews/lens-desktop.jpg) / [手机](previews/lens-mobile.jpg) |
| `satin` 彩雾玻璃 | 整面细砂纹，玉绿、玫瑰与香槟色在内部漫射 | [桌面](previews/satin-desktop.jpg) / [手机](previews/satin-mobile.jpg) |
| `laminate` 夹层玻璃 | 加强细砂哑光前表面与内部杏色、浅蓝染色层的分离，减弱连续镜面边缘，保留较直侧壁与底部夹层厚度 | [桌面](previews/laminate-desktop.jpg) / [手机](previews/laminate-mobile.jpg) |

## 素材与实现

三张 [lens.png](assets/lens.png)、[satin.png](assets/satin.png)、[laminate.png](assets/laminate.png) 均由内置 `image_gen` 生成，尺寸为 1122×1402，外部为 alpha 透明背景；当前合计约 5.7 MiB，仅作为本地 Demo 素材。完整提示词与工具记录见 [assets/provenance.json](assets/provenance.json)，提示词也嵌入 PNG 元数据；初版主任务扫描记录为 3 张栅格、0 张缺失来源。`~/Downloads/玻璃5.jpg`、`玻璃6.jpg`、`玻璃7.jpg` 用于材质参考，没有直接用作页面资产。

针对审阅意见，主任务用内置 `image_gen` 编辑初版夹层玻璃，并以用户的 `玻璃7.jpg` 为第二张材质参考，替换了 `assets/laminate.png`。修订目标是更明显的哑光前表面、面下染色层与柔化边缘反光，保持轮廓和透明外部。`provenance.json` 保留 `initial_prompt`、完整编辑 `prompt`、`revision` 与参考记录；主任务确认新提示词已嵌入替换 PNG。水晶软玻璃、彩雾玻璃与 QWERTY 形态沿用审阅接受的版本。

[index.html](index.html) 先加载同级旧原型的 [prototype.css](../smoked-glass-20261003/prototype.css)，再加载本轮 [materials.css](materials.css)；[prototype.js](prototype.js) 复用 `../smoked-glass-20261003/assets/` 内的应用图标，Lucide 也由该目录的 `lucide.min.js` 提供。运行或复制时须保持两个原型目录的相对位置。

完整键身是静态栅格，悬停时随键面上移 3px，按压时下移 2px 并缩放至 0.985，辅以亮度变化；不是实时 3D 光线追踪，也没有随背景或视角变化的真实动态折射。文字与图标独立叠放，按钮保留名称、键位及可访问语义，装饰图片不接收指针事件。选中状态另有底部短线，空键不铺设玻璃图片。

名称区域固定 30px、最多两行，完整名称可从选中详情、标题提示和可访问标签读取。手机仅键盘区域横向滚动，38 应用场景允许页面向下延伸。减少动态效果沿用共享样式，关闭动画与过渡；这不等于所有状态位移都被移除。

## 运行与交互

主任务已在 8766 提供以 `prototypes` 为根的服务，直接复用。需要重新启动时，从项目根运行以下命令；这是启动说明，本次文档整理未另起服务：

```sh
python3 -m http.server 8766 --bind 127.0.0.1 --directory docs/features/FEAT-001-app-switcher/prototypes
```

访问 [水晶软玻璃](http://127.0.0.1:8766/glass-body-20261004/?material=lens)、[彩雾玻璃](http://127.0.0.1:8766/glass-body-20261004/?material=satin)、[夹层玻璃](http://127.0.0.1:8766/glass-body-20261004/?material=laminate)。材质选择同步 URL；键位与场景仅在本页内存中，不保存系统配置。

鼠标点击或映射键模拟激活，方向键选择、Enter 确认、Esc 收起，随后可重新唤出。桌面指针拖拽和设置中的键位调整均支持移动或交换；触摸使用键盘区域滚动及设置改键。预览选项包含日常、38 应用、长名称、空列表、失败与减少动态效果。

「按键材质特写」打开包含三枚大键帽的弹窗；点击样本即选用材质并关闭。弹窗开启时背后的映射键不会激活应用；手机以可滚动的单列展示三枚样本。

## 预览与验证

上表三张桌面截图为 1280×720。手机 CSS 视口经主任务 DOM 核对为 390×844，当前文件采用两种捕获方式：水晶与彩雾手机图为视口截图，工具输出 375×812（缩放内容）；夹层手机图为重新加载后的有效整页截图，工具输出 375×870，本次 `sips` 已核对该尺寸。此前异常的 375×211 视口截图已被替换，不再作为验证依据。夹层修订后的 `laminate-desktop.jpg` 和 `material-closeup.jpg` 均已重截，文件尺寸为 1280×720；截图像素不等同于 CSS 视口。补充预览：[504×853](previews/user-504.jpg)、[三材质特写](previews/material-closeup.jpg)、[彩雾 38 应用](previews/satin-dense-desktop.jpg)、[水晶黑底](previews/lens-black-ground.jpg)。

以下为主任务于 2026-10-04 提供的夹层素材修订前实际 CUA 记录；此次素材替换后的重截图单独记录于上文，文档整理未重跑浏览器测试：

- 图片全部加载，页面无横向溢出；两行名称区域为 30px。普通桌面面板底部 658px、页面页脚顶部 680px。
- 密集场景显示 38 个应用，图标与名称无重叠；面板底部 748px、页面页脚顶部 764px，页脚随页面下移。
- 点击 W 模拟切换微信，键盘 G 模拟切换 Chrome，实际指针拖拽 W → Q 成功。
- 特写弹窗内按 G 不激活背后应用；点击样本切换材质并关闭弹窗，手机第三个样本可滚动到达。
- 空列表可恢复，失败时保留面板及可重试状态，长名称保留完整语义与 30px 两行区域；减少动态模式的动画为 `none`。
- 黑底截图已保存，白底选择器已验证；浏览器日志为空。

初次文档整理实际执行 `node --check docs/features/FEAT-001-app-switcher/prototypes/glass-body-20261004/prototype.js` 通过（Node.js v22.14.0）。此次同步用 `sips` 核对替换素材仍为 1122×1402 且有 alpha 通道，并核对重截图尺寸；用 `stat` 重新核对三张 PNG 总量约 5.7 MiB，旧字节数不再适用。

主任务已运行一次 Impeccable detector：曾提示继承的 `kbd` 深色背景对比度，但浏览器实际计算背景已被覆盖为 `rgba(255, 255, 255, 0.4)`；边框与阴影提示对应本轮有意采用的材质表达。保留这些提示，不据此声称完整 WCAG AA 合规。

## 审阅与边界

定向材质审阅已接受水晶软玻璃、彩雾玻璃及当前 QWERTY 形态。夹层玻璃问题已由审阅者确认解决：漫射哑光前表面与内部染色层可区分，材质与水晶软玻璃形成区别，未发现可读性回归。最终复核确认夹层材质修正与移动端截图回归均已解决，给出 `ship`，该评分仅覆盖这两项，不代表完整产品验收。仍待 owner 选择，不视为发布批准。此 README 仅记录本轮候选系统，不将局部材质提升为全局规范，不修改 `DESIGN.md` 或 `.impeccable/design.json`；已批准的生产设计继续有效。

本轮不涉及原生 SwiftUI 发布，已安装的 AppSwitcher 0.6.0 不变；没有新安装包、安装替换、提交或推送。浏览器中的应用激活均为模拟，不代表原生切换或发布验收。
