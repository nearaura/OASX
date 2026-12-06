# 主题代码结构方案

```text
app/lib/
  themes/                       主题数据和文件，不依赖 ui/ 或 Mix
    theme_pack.dart             六分区模型、解析与继承
    builtin_themes.dart          内置主题数据
    theme_pack_validator.dart   字段、ZIP 与素材校验
    theme_library.dart          导入、加载、删除、导出
  state/
    appearance_state.dart       Riverpod：模式、配色来源、主题选择和持久化
  ui/
    themes/
      app_theme.dart            解析结果与应用主题装配入口
      palette.dart              种子色推导、明暗语义色和对比度
      typography.dart           字体角色及旧版文字基线
      tokens.dart               静态命名的 Mix 令牌
      theme_scope.dart          将解析结果提供给 MixScope
      material_theme.dart       同一解析结果映射为 ThemeData
      surfaces.dart             仅定义材质参数，不构造 Widget
      motion.dart               动效参数与减少动画处理
      styles/                   跨域复用的卡片、工具栏等基础 Styler
    common/
      surfaces/
        theme_surface.dart      普通表面的 Mix 渲染部件
        liquid_surface.dart     液态玻璃库适配部件
      app_overlay.dart          弹层入口，使用 liquid_surface
    skeleton/                   沿用现有结构；窄屏底栏消费玻璃参数
    <业务域>/
      <部件>.dart               组件行为与组合
      <部件>_style.dart         仅在有业务专属样式时建立，不强制每域一份
    settings/appearance/        模式、配色、材质和主题包管理界面
```

按职责逐步落文件，不预先创建空目录或每种控件一个类。平台存储差异通过 theme_library 的原生／Web 实现处理，不让 UI 判断文件系统。`themes/` 保存主题输入，`ui/themes/` 负责解析为 Flutter 视觉数据；state 不反向依赖业务页面。

数据流：`外观选择 + ThemePack → 明暗主题解析结果 → ThemeData / MixScope / 玻璃参数 → 页面组件`。主题解析是无副作用的计算，文件导入与持久化由状态和存储层处理。

#### Mix 的实际落点

依据项目 package_config 解析的本地 `mix-2.5.0/lib/src/` 源码，而非仅依据技能示例：

| 源码机制 | OASX 使用方式 |
|---|---|
| `theme/mix_theme.dart`：MixScope 是 InheritedModel，支持 colors、textStyles、spaces、radii、borders 等映射 | tokens.dart 只声明稳定名字，theme_scope.dart 提供当前值；主题变化更新 scope，不缓存已解析 Spec |
| `theme/tokens/mix_token.dart`：普通令牌查最近 scope；ContextToken 可从 context 求默认值 | OASX 语义色和字阶用具名令牌；只有确需桥接框架上下文时用稳定的 ContextToken，不在 build 中新建 resolver |
| `core/prop.dart`：Prop 延迟解析值、令牌和 Mix 属性，合并不是一律深合并 | Styler 保留令牌引用；局部覆盖显式表达，不把 ThemePack JSON 合并规则与 Mix 属性合并混用 |
| `core/style_builder.dart`：解析样式、活动变体、交互状态、动画及 modifier | 直接用 Mix 的 hover／press／focus 变体和动画，不自建状态样式分发器 |
| `specs/box/box_widget.dart`：Box 将 BoxSpec 映射到 Container | Mix 承担普通几何和装饰；液态折射交给玻璃库，不假定 Box 自带玻璃渲染 |
| `theme/material/material_theme.dart`：Material 映射来自当前 Theme | 以 OASX 解析结果同时生成 Material 和 Mix 值，不让两套默认配色各自生效 |

MaterialApp.router 的 builder 在当前 Theme 下包装 theme_scope，再包住路由 child，使 Navigator 和 Overlay 位于同一应用 scope 内。局部预览或独立 Overlay 若跨出局部 scope，需要显式传递对应令牌；不能依赖 InheritedTheme.captureAll 自动携带 MixScope。局部覆盖使用 MixScope.inherit，避免普通嵌套 scope 丢失祖先令牌。

共享样式放 ui/themes/styles；业务样式留在业务域。样式对象负责外观，Widget 保留输入、焦点、语义和回调。既有 Material 控件通过 ThemeData／组件 Theme 接入；不为了“全部 Mix”重造输入行为。旧列宽和业务专属尺寸保留在对应样式，不把所有数字都升格成全局 token。首次实现使用现成 Styler，无需新增自定义 Spec 或代码生成器。

#### Mix lint

在 analysis_options.yaml 的 plugins 注册 mix_lint ^2.0.1，无需添加开发依赖或 custom_lint。启用 token_reference_outside_mix（error）、base_style_after_variant、inline_token_definition、variants_without_base_style；分别检查令牌误传普通 Flutter API、基础样式与变体顺序、内联令牌和缺少基础样式。不启用链长及写法偏好规则，不添加自制目录扫描。

#### 液态玻璃接入

已接入 pub.dev 的 liquid_glass_widgets 1.16.1，源码参考仍为本地仓库。只通过库的公共入口绘制。支持 Impeller 的后端使用 AdaptiveGlass premium；Web／Skia 使用公开的 LightweightLiquidGlass，并显式绑定页面背景采样键。高对比度请求交由 AdaptiveGlass 使用库的无障碍降级。

该库没有 Material／Cupertino 设计系统切换开关。Material 集成是亮度桥接（brightnessResolver: Theme.maybeBrightnessOf）及 Material 祖先支持，不会把 Glass 控件改成 Material 外观。GlassSurfaceStyle.solid 仅改变表面材质，也不是 Material 模式。

| 能力 | 对 OASX 的用法 |
|---|---|
| AdaptiveGlass：自定义形状、颜色、厚度、折射、模糊、高光与饱和度 | 作为弹层与底栏的材质表面，内部放 Mix 样式及原有图标 |
| GlassThemeData／GlassThemeSettings：明暗参数、色彩、圆角和交互设置 | 从 OASX 主题映射，避免库默认苹果蓝、字号与圆角成为第二套主题 |
| GlassDialog、GlassModalSheet、GlassPopover、GlassMenu | 评估其弹层行为和现有路由的适配；默认尺寸不满足旧版要求时使用自定义内容和容器 |
| GlassTabBar、GlassScaffold：底栏、合成次序、安全区和边缘渐隐 | 仅在窄屏底栏评估；不得因此改动现有菜单目的地或桌面布局 |
| quality minimal／standard／premium 与自适应、无障碍控制 | 利用库内已有渲染选择，不另建质量状态机；premium 依赖 Impeller，Skia／Web 使用轻量路径 |
| 液态形变、弹簧、交互高光与过渡 | 只在允许区域采用，遵守减少动画；不默认启用整套苹果转场 |

每个 Layout 实例持有自己的 LiquidGlassScope，ThemeBody 只采样页面背景和正文，排除底栏及弹层。不同保留路由不得共用一个采样键。showAppDialog／showAppSheet 在打开前获取页面采样键，显式传给弹层，避免 Navigator 的 Overlay 丢失局部 scope。浅色玻璃使用 clear 色彩模式保留雾蓝底色，避免库默认亮度归一化造成灰色实心观感。主题解析结果变化时重建轻量采样实例，防止底栏保留上一套明暗背景；滚动与动图的持续采样仍需单独验证。

库还提供按钮、输入框、开关、列表和导航栈，但本项目不全面替换这些控件。应用初始化与全局玻璃配置在 App 入口完成，材质参数来自 surfaces.dart；弹层入口和窄屏底栏挂载材质，普通内容不会因位于全局配置下自动变玻璃。保留 skeleton 的路由和布局职责，不为接入材质直接替换整个骨架。

库技能已复制至 `.agents/skills/liquid-glass-widgets/`。其中推荐的玻璃按钮、顶栏等使用场景不扩展本项目范围：仍仅允许弹层和窄屏底栏；不嵌套折射玻璃。技能原文保留，项目边界以本设计及用户要求为准。


## 依赖方向（硬规则）

页面 → 部件 → 样式 → 令牌，依赖只能从上往下，反向一条都不许。

## 样式拆分与复用

- 不要求每个业务域都建 style.dart，更不要求每个 Widget 一份样式文件。
- 通用卡片、文本、工具栏样式在 ui/themes/styles/；同样外观直接使用，不复制到业务域。
- 只有业务专属几何或状态组合才放本域命名明确的样式文件，例如 overview_style.dart；不把业务执行状态处理塞进样式。
- 多个业务域确实复用相同样式后，提取到 ui/themes/styles/；共同使用的交互／渲染部件提取到 ui/common/。仅同一数字相同，不足以证明需要抽象。
- 样式可以依赖同层共享基础样式并向下引用令牌，但不得循环依赖或让共享样式引用业务专属样式。
