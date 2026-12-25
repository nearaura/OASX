# 页面切换动画候选

> 2026-12-25。范围：OASX 标准页面路由的切换观感，重点是主视区的菜单/路径切换。方法：核对 Flutter 3.50.1 SDK 自带转场、pub.dev 上的常用实现、dsh-Go 的既有做法与 OASX 当前导航。
> 本文记录调研、试做结果与最终选择；正式规则落在 [骨架的页面切换转场](../openspec/changes/skeleton/design.md#5-动效与反馈)。

## 1. 结论

1. **不采用 dsh-Go 的页面切换效果。** dsh-Go 的 `AppPageTransitionsBuilder` 是 iOS 式横向推入：新页从右侧进入，上一页向左退并变暗；另带回退跟手、预测返回钩子和 `CardOrigin` 卡片展开。dsh-Go 的页面模型是「聊天为家 + 抽屉 + 一律 push」，设计文档也只定义「推入二级页」。OASX 是常驻两级菜单，选目的地时用 `replacePath` 替换栈顶，没有 dsh-Go 里那种被盖住的下层页面，照搬会出现「新页对着空背景推入」。
2. **OASX 的页面切换默认使用淡入淡出；保留翻转，移除翻页和立方体。** 翻页和立方体试做后在真实页面与玻璃、模糊背景上的观感问题明显，当前不再提供。翻转仍只绕水平轴（屏幕左右方向）上下翻转，不做左右翻，也不做绕竖直轴的水平翻转。
3. **最终提供四种可切换样式：无（无动画，直接切换）、翻转、淡入淡出、共享轴。** 在「设置 → 外观 → 页面切换动画」中选择，默认选中淡入淡出。翻转分前后两段；淡入淡出先让旧页淡出，再让新页淡入并从 0.92 放大到 1；共享轴让旧页和新页沿同一轴滑动并配合淡入淡出。动画样式时长沿用 `AppMotion.page`（600ms），「无」样式和系统减少动画时直接切换。
4. **共享轴按窗口布局选择轴向，方向由层级和菜单顺序决定。** 窄屏用水平轴，中屏和宽屏用竖直轴；向下时新页从下方或右侧进入、旧页向上方或左侧退出，向上时反向。淡入淡出不表达空间方向。淡入淡出和共享轴在当前工程内按 Material Motion 的曲线与时长自研，没有引入 `animations` 包。
5. **最大的实现约束不是动画本身，而是 `replacePath`。** auto_route 11.2 的 `replacePath` 先移除旧页再推入新页。需要动画时要看到「旧页退出、新页进入」，切换期间旧页和新页必须同时存在；当前实现在需要动画时改为先 `markUrlStateForReplace()` 再 `pushPath()`，等新页进入动画完成后再移除旧页，历史仍保持替换语义；「无」样式和减少动画直接替换。

## 2. 候选清单

| 类别 | 效果 | 来源 / 典型实现 | 特点 | 对 OASX 的适配 |
|---|---|---|---|---|
| 无动画 | 即时切换 | 任意路由直接替换 | 无过渡，最便宜 | **已实现**为「无」样式；系统减少动画、启动首屏 |
| 淡化 | 交叉淡入淡出 | `FadeTransition`、`AnimatedSwitcher` | 不表达方向，只表达状态变化 | 兜底，适合状态切换；不适合菜单层级 |
| 水平推入 | 新页从右滑入，旧页左移变暗 | Flutter `CupertinoPageTransitionsBuilder`；dsh-Go 的当前实现 | iOS 原生观感，跟手返回成熟 | **排除**；与 OASX 的上下层级不符 |
| 上下滑动 | 新页从上/下平移进入 | `SlideTransition`、`PageRouteBuilder` | 方向直观、成本低、文字清楚 | 共享轴的基础；当前不单独提供 |
| 共享轴 | 旧页和新页沿同一轴滑动并配合淡入淡出 | Material Motion 的 `SharedAxisTransition`（`animations` 包） | 方向、层级清楚；中屏和宽屏纵向、窄屏横向 | **已实现**为「共享轴」；轴向随窗口布局，方向随层级/菜单；不引入 `animations` 包 |
| 淡出再淡入 | Fade through | Material Motion 的 `FadeThroughTransition`（`animations` 包） | 旧页先淡出，新页再淡入并从 0.92 放大到 1；不表达方向 | **已实现**为「淡入淡出」；不表达空间方向 |
| 缩放 | 新页由小放大并淡入，旧页淡出 | Flutter `ZoomPageTransitionsBuilder` | Android Q 风格，节奏紧凑 | 可作低端机降级方案；不表达上下关系 |
| 向上揭示 | 新页从底部裁切揭示，旧页微退 | Flutter `OpenUpwardsPageTransitionsBuilder` | Android P 风格，轻微层次 | 可评估的轻量备选，偏「揭示」而非「翻转」 |
| 淡入上移 | 新页淡入并上移 | Flutter `FadeUpwardsPageTransitionsBuilder` | Android O 风格，柔和 | 与共享轴近似，当前不单独提供 |
| 水平前移 | 新页淡入并水平进入 | Flutter `FadeForwardsPageTransitionsBuilder` | Android U 风格，Material 3 默认方向感 | **排除**；方向不符 |
| 容器变换 / Hero | 卡片或共享元素变形为页面 | Material Motion `OpenContainer`、`Hero`；dsh-Go 的 `CardOrigin` | 空间连续感最强，适合卡片进详情 | 不用于菜单切换；是否用于卡片进详情另定 |
| 上下翻转 | 整页绕水平轴翻走/翻入 | 自研 `Transform` + `Matrix4.rotateX` | 与上下层级直接对应；需要同时画旧页和新页 | **已实现**为「翻转」样式；旧页先翻走，新页再翻入 |
| 立方体 | 两页绕水平轴同时旋转 | 自研或第三方 3D 转场 | 立体感强，但容易抢内容 | **已移除**；试做后不适合当前页面 |
| 上下翻页 / 翻书 | 整页以上缘或下缘为铰链翻转 | 自研 `Transform` + `Matrix4.rotateX` | 更接近翻书；拟物卷角成本高 | **已移除**；试做后问题明显，不再提供 |
| 扭曲波纹 | 着色器波纹带出新页 | dsh-Go 的 `DistortionWaveRoute`（模式切换） | 视觉冲击强，依赖 shader | 不推荐用于常规页面切换；作为独立特效保留判断 |
| 弹簧 / 跟手 | 拖动进度由手指驱动，松手弹簧落位 | `SpringSimulation`、预测返回 | 提升手感，但不是独立的转场空间效果 | 本期不做自定义跟手；返回走系统返回/按钮，避免与页面转场方向冲突 |

补充：

- **Material Motion** 的四个模式是容器变换（Container transform）、共享轴（Shared axis，分 X/Y）、淡出再淡入（Fade through）、淡入淡出（Fade）。OASX 采用共享轴和淡出再淡入作为可选 2D 转场：共享轴在窄屏横向、其余布局纵向，方向由层级和菜单顺序决定；淡出再淡入不表达方向。翻转继续作为 3D 转场保留。
- **自动缩放的 Flutter 自带转场**还包括 `PredictiveBackPageTransitionsBuilder` 和 `PredictiveBackFullscreenPageTransitionsBuilder`，它们服务于 Android 预测返回的 peek 效果，重点是手势预览而非进入样式；OASX 不移植 dsh-Go 的预测返回钩子。
- **手势跟手**可以叠加在任意空间效果上，也可以完全不做。它是交互方式，不是「页面从哪来」的独立答案；本稿把它和空间效果分开看。

## 3. Flutter 里的落地路径

### 3.1 SDK 自带

Flutter 3.50.1 可用的 `PageTransitionsBuilder`：`FadeUpwardsPageTransitionsBuilder`、`OpenUpwardsPageTransitionsBuilder`、`ZoomPageTransitionsBuilder`、`FadeForwardsPageTransitionsBuilder`、`CupertinoPageTransitionsBuilder`、`PredictiveBackPageTransitionsBuilder`、`PredictiveBackFullscreenPageTransitionsBuilder`。通过 `ThemeData.pageTransitionsTheme` 按平台映射；`PageRouteBuilder`/auto_route `CustomRoute` 可单独覆盖某条路由。

OASX 把自研的 `AppPageTransitionsBuilder` 映射到所有平台（[app_theme.dart](../../app/lib/ui/themes/app_theme.dart)），因此在 Flutter `Theme` 下是全局页面观感。`auto_route` 的 `MaterialRouteTransitionMixin` 从 `material_ui` 的 `Theme` 读取页面切换表；[app.dart](../../app/lib/app.dart) 的导航器上方还需要挂一层只负责页面切换的 `AppPageTransitionsTheme`，实际 `AutoRoute` 页面才会使用自研实现。翻转、淡入淡出和共享轴不按平台分叉；共享轴只按窗口宽高比选择轴。当前标准页面路由（含登录、首次配置等独立页）使用，弹层与对话框例外。

### 3.2 官方 `animations` 包

`animations`（publisher: flutter.dev）提供 Material Motion 的现成实现：`OpenContainer`、`SharedAxisTransition`、`FadeThroughTransition`、`FadeScaleTransition`，以及做子页面切换的 `PageTransitionSwitcher`。OASX 最终没有引入这个包：共享轴需要按窗口布局切换轴并跟随 OASX 的层级方向，淡入淡出和共享轴还需要保留主壳的透明壁纸背景；这些在 `AppPageTransitionsBuilder` 内按 Material Motion 的曲线和时长实现，不新增第三方依赖。

### 3.3 第三方转场包

`page_transition`、`page_animation_transition`、`go_transitions`、`turn_page_transition` 等提供滑入、淡入、缩放、旋转、尺寸、卷页等现成路由。它们的强项是开箱即用，弱项是大多只覆盖 2D 位移组合，3D 翻转通常仍需 `PageRouteBuilder` 或 `CustomRoute` 里自定义；引入一个包还会把页面切换的节奏、方向和减少动画逻辑分散到包 API 上。当前没有引入新包的必要。

### 3.4 自研翻转、淡入淡出和共享轴

Flutter 没有内置的整页翻转、淡入淡出或按布局切换轴向的共享轴 `PageTransitionsBuilder`，需要自己写：

- 翻转用 `Matrix4.identity()..setEntry(3, 2, 0.001)..rotateX(angle)` 一类的透视矩阵，配合 `Transform` 和 `ClipRect`，只改 X 轴旋转。
- **翻转**：前一半旧页从 0 转到 ±90°，后一半新页从相反一侧转到 0；中点两页都接近侧立，不要留下空背景。
- **淡入淡出**：旧页在进入前 30% 淡出，新页随后淡入并从 0.92 放大到 1；不表达方向，也不旋转。
- **共享轴**：旧页和新页沿同一轴滑动 30dp 并配合淡入淡出。轴由窗口布局决定，窄屏水平，中屏和宽屏竖直；方向由层级和菜单顺序决定，向下时新页从下方或右侧进入、旧页向上方或左侧退出，向上时反向。
- 翻转、淡入淡出和共享轴都通过 `animation` 处理进入页、`secondaryAnimation` 处理被覆盖页；需要动画的样式下旧页在进入动画结束后才从栈里移除，「无」样式和减少动画直接替换。
- 主壳页面本身依赖外层的主题壁纸，转场不叠加不透明填充色；整页包含玻璃和模糊时，先测帧率再决定是否加图层缓存，不默认拷贝 dsh-Go 的 `_Recede` 快照方案。

## 4. 对 OASX 的建议

1. **方向语义**：目标在当前目的地下方或更深层时视为向下，返回、目标在上方或更浅层时反向；同级菜单比较上下顺序，父子层级把进入子级视为向下，无法判断时按前进方向。翻转向下时旧页向上翻走、新页从下方翻入；共享轴向下时新页从下方或右侧进入、旧页向上方或左侧退出；淡入淡出不使用方向。
2. **样式设置**：在「设置 → 外观 → 页面切换动画」提供无（无动画，直接切换）、翻转、淡入淡出、共享轴四项，默认选中淡入淡出，选择持久化到外观设置；旧样式或无法解析的值回落默认淡入淡出。样式只影响视觉，不改变路由、方向规则或减少动画行为。
3. **动作范围**：标准页面路由（菜单/路径替换、push/pop，以及登录、首次配置等替换切换）在需要动画时使用该转场，「无」样式和系统减少动画直接替换；启动门事实就绪后的 `replaceAll` 不作为旧页退出的配对场景；弹层、对话框不套用。
4. **不保留 dsh-Go 的横向推入、上一页左移变暗、20dp 边缘水平拖拽、预测返回钩子和 `CardOrigin` 卡片展开。** `SheetRecede` 是弹层行为，和页面切换分开，不随这次排除。
5. **替换语义不变**：菜单选择仍是替换当前栈顶，不增加返回历史；动画只是视觉层。需要动画时要做完整的「旧页退出」，替换时旧页必须保留到新页进入动画结束。
6. **时长与降级**：翻转、淡入淡出和共享轴沿用主题的 600ms 页面级时长，不区分灵动档；「无」样式和减少动画时直接切换，不执行这些样式。翻页和立方体不再提供。

## 5. 参考

- Flutter 3.50.1 SDK：`widgets/page_transitions_builder.dart`、`material/page_transitions_theme.dart`、`cupertino/route.dart`。
- pub.dev：`animations` 3.0.0（flutter.dev）、`page_transition` 2.2.2；以及 `page_animation_transition`、`go_transitions`、`turn_page_transition` 的包说明。
- dsh-Go 本地源码与文档：`D:/Project/dsh-Go/app/lib/ui/theme/page_transitions.dart`、`docs/design/page-design.md` §5、`docs/design/polish-guide.md` §2、`docs/architecture.md` 的路由说明。
- OASX：`app/lib/ui/themes/page_transitions.dart`、`app/lib/ui/skeleton/skeleton.dart`、`app/lib/ui/skeleton/router/app_router.dart`、[theme 动效规范](../openspec/changes/theme/polish-guide.md#4-动效)。
