# styled_widget → exui 映射表

本表盘点 styled_widget 0.4.1 的公开链式 API（Widget 48 项、Text 16 项、TextSpan 12 项、Icon 2 项、List 4 项），作为必须支持的能力清单。以 exui 1.0.11 为基础复用完整实现，缺少效果、参数或属性保留能力时补最小适配或定点修正。另登记选定的 exui 基础补充方法及参数范围。共 82 项必需能力均已有对应实现和效果测试。上游源码核对后，Widget 公开链式方法为 48 项，原表的 49 项为计数错误。

每项必需能力均包含原方法支持的参数、key、默认值、动画选项和回调组合。静态方法使用 exui 或 style_gap.dart，动画使用 style_animation.dart。

## Widget（`StyledWidget on Widget`）

| styled_widget | 新写法 | 说明 |
| --- | --- | --- |
| `animate(duration, curve)` | `animate(duration, curve)` | 外层动画作用域，内层 animated 方法读取 duration 和 curve。 |
| `parent(fn)` | `parent(fn)`（gap） | 只是把当前 widget 交给父构造器。 |
| `padding(all/horizontal/vertical/top/bottom/left/right)` | `padding` / `paddingAll` / `paddingSymmetric` / `paddingOnly` | 静态使用 EdgeInsets，动画使用 animatedPadding。 |
| `paddingDirectional` | `paddingDirectional(...)`（gap） | 支持方向边距，亦可直接 padding(EdgeInsetsDirectional(...))。 |
| `opacity(value, alwaysIncludeSemantics)` | `opacity(value, alwaysIncludeSemantics: ...)` | 参数一一对应。 |
| `offstage(offstage)` | `offstage(...)`（gap） | exui 无 Offstage。 |
| `alignment(alignment)` | `align(alignment: ...)` | 默认对齐方式相同。 |
| `backgroundColor(color)` | `coloredBox(color)` | 等价于 `ColoredBox`。 |
| `backgroundImage(DecorationImage)` | `decoratedBox(decoration: BoxDecoration(image: ...))`，或 `imageBox(...)` | `imageBox` 需要拆开 `DecorationImage` 字段；保留原字段时用前者。 |
| `backgroundGradient(gradient)` | `gradientBox(gradient)` | 等价于 `BoxDecoration(gradient: ...)`。 |
| `backgroundLinearGradient(...)` | `gradientBox(LinearGradient(...))` | 参数原样传入。 |
| `backgroundRadialGradient(...)` | `gradientBox(RadialGradient(...))` | 参数原样传入。 |
| `backgroundSweepGradient(...)` | `gradientBox(SweepGradient(...))` | 参数原样传入。 |
| `backgroundBlendMode(mode)` | `decoratedBox(decoration: BoxDecoration(backgroundBlendMode: mode))` | exui 无单独方法。 |
| `backgroundBlur(sigma)` | `backgroundBlur(sigma)`（gap） | 使用 `BackdropFilter` + `ImageFilter.blur`。 |
| `borderRadius(all/topLeft/...)` | `decoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.only(...)))` | 逐角构造与原实现一致。 |
| `borderRadiusDirectional` | `borderRadiusDirectional(...)`（gap） | exui 无方向圆角方法。 |
| `clipRRect(...)` | `clipRRect(borderRadius: BorderRadius.only(...), clipBehavior: ...)` | exui 的圆角裁剪。 |
| `clipRect(clipper, clipBehavior)` | `clipRect(...)`（gap） | exui 无 `ClipRect`。 |
| `clipOval()` | `clipOval()` | 等价。 |
| `border(...)` | `borderedBox(border: Border(...))` | 边框参数原样构造。 |
| `decorated(color/image/border/...)` | `decoratedBoxDecoration(...)` | 方法覆盖全部 `BoxDecoration` 字段与 `position`。 |
| `elevation(elevation, borderRadius, shadowColor)` | `elevation(...)`（gap） | `Material` 阴影语义无法由 `BoxDecoration` 等价表达。 |
| `neumorphism(...)` | `neumorphism(...)`（gap） | 渐变与双侧阴影算法保留原实现。 |
| `boxShadow(...)` | `shadowedBox(...)` | 单层 `BoxShadow`，参数同名。 |
| `constrained(...)` | `constrainedBox(constraints: ...)` 或 `constrained(...)` | `width`/`height` 可用 `BoxConstraints.tighten` 组合。 |
| `width(w)` / `height(h)` | `sizedWidth(w)` / `sizedHeight(h)` | 生成 `SizedBox`，与原 `ConstrainedBox.tightFor` 等价。 |
| `ripple(...)` | `ripple(...)`（gap） | `InkWell` + 祖先 `GestureDetector.onTap` 的行为保留。 |
| `rotate(...)` | `rotate(...)`（gap） | `Transform.rotate`。 |
| `scale(...)` | `scale(...)`（gap） | `Transform` + `Matrix4.diagonal3Values`。 |
| `translate(...)` | `translate(...)`（gap） | `Transform.translate`。 |
| `transform(...)` | `transform(...)`（gap） | `Transform`。 |
| `overflow(...)` | `overflow(...)`（gap） | `OverflowBox`；styled_widget 0.4.1 把 `maxWidth` 误传为 `minWidth`，适配保留正确参数并在测试中固定。 |
| `scrollable(...)` | `scrollable(...)`（gap） | `SingleChildScrollView`。 |
| `expanded(flex)` | `expandedFlex(flex)` | 参数默认值相同。 |
| `flexible(flex, fit)` | `flex(flex: flex, fit: fit)` | 参数默认值相同。 |
| `positioned(...)` | `positioned(...)` | 参数同名。 |
| `positionedDirectional(...)` | `positionedDirectional(...)`（gap） | exui 无方向定位。 |
| `safeArea(top/bottom/left/right)` | `safeArea(...)` | 参数同名。 |
| `semanticsLabel(label)` | `semanticsLabel(label)`（gap） | `Semantics.fromProperties`。 |
| `gestures(...)` | `gestureDetector(...)` 与手势组合适配 | gestures(onTapChange: ...) 复用 exui gestureDetector，按下为 true，点击或取消为 false，原回调先执行。 |
| `aspectRatio(aspectRatio)` | `aspectRatio(...)`（gap） | exui 无 AspectRatio。 |
| `center(widthFactor/heightFactor)` | `center(...)` | 参数同名。 |
| `fittedBox(fit, alignment)` | `fittedBox(fit: ..., alignment: ...)` | 参数同名。 |
| `fractionallySizedBox(...)` | `fractionallySizedBox(...)`（gap） | exui 无 FractionallySizedBox。 |
| `card(...)` | `card(...)`（gap） | exui 无 Card。 |
| `limitedBox(...)` | `limitedBox(...)`（gap） | exui 无 LimitedBox。 |

## Text（`StyledText on Text`）

本地 exui 修正 Text 与 Text.rich 的重建逻辑，连续修改样式时保留内容、span 树、key、缩放、语义标识、hyphens 和其他全部原生属性。textStyle 合并传入样式字段，其他样式方法保留原 inherit。

| styled_widget | 新写法 |
| --- | --- |
| `textStyle(style)` | `textStyle(style)` |
| `textScale(factor)` | `textScale(factor)` 或 `withTextScaler(TextScaler.linear(factor))` |
| `bold()` / `italic()` | `bold()` / `italic()` |
| `fontWeight(w)` / `fontSize(s)` / `fontFamily(f)` | `fontWeight(...)` / `fontSize(...)` / `fontFamily(...)` |
| `letterSpacing(s)` / `wordSpacing(s)` | `letterSpacing(...)` / `wordSpacing(...)` |
| `textShadow(...)` | `shadows([Shadow(...)])` |
| `textElevation(...)` | `textElevation(...)`（gap，保留原阴影公式） |
| `textColor(c)` | `styled(color: c)` |
| `textAlignment(a)` | `withTextAlign(a)` |
| `textDirection(d)` | `withTextDirection(d)` |
| `textBaseline(b)` | `styled(textBaseline: b)` |
| `textWidthBasis(w)` | `withWidthBasis(w)` |

## TextSpan（`StyledTextSpan on TextSpan`）

全部由 style_gap.dart 的 TextSpanGapStyle 提供，与原方法同名。

| styled_widget | 新写法 |
| --- | --- |
| `textStyle(style)` | `textStyle(style)` |
| `bold()` / `italic()` | `bold()` / `italic()` |
| `fontWeight(w)` / `fontSize(s)` / `fontFamily(f)` | `fontWeight(w)` / `fontSize(s)` / `fontFamily(f)` |
| `letterSpacing(s)` / `wordSpacing(s)` | `letterSpacing(s)` / `wordSpacing(s)` |
| `textShadow(...)` / `textElevation(...)` | `textShadow(...)` / `textElevation(...)` |
| `textColor(c)` / `textBaseline(b)` | `textColor(c)` / `textBaseline(b)` |

每个方法只修改指定属性，保留 text、children、recognizer、语义、鼠标回调和 locale 等原生字段。

## Icon（`StyledIcon on Icon`）

| styled_widget | 新写法 |
| --- | --- |
| `iconSize(size)` | `withSize(size)`（Icon）或 `iconSized(size)`（IconData） |
| `iconColor(color)` | `withColor(color)`（Icon）或 `iconColored(color)`（IconData） |

Icon 扩展已修复 fontWeight 遗漏，size/color 连续修改保留其余全部原生属性。

## List（`StyledList on List<Widget>`）

| styled_widget | 新写法 |
| --- | --- |
| `toColumn(...)` | `column(...)` |
| `toRow(...)` | `row(...)` |
| `toStack(...)` | `stack(...)` |
| `toWrap(...)` | `toWrap(...)`（gap） |

## 列表构造（Widget 列表 → 列表扩展）

| 原生构造 | 新写法 | 参数 |
| --- | --- | --- |
| `Row(children: [...])` | `[...].row(...)` | `mainAxisAlignment`、`mainAxisSize`、`crossAxisAlignment`、`textDirection`、`verticalDirection`、`spacing`、`textBaseline` |
| `Column(children: [...])` | `[...].column(...)` | 同上 |
| `Stack(children: [...])` | `[...].stack(...)` | `alignment`、`textDirection`、`fit`、`clipBehavior` |
| `Wrap(children: [...])` | `[...].toWrap(...)` | `direction`、`alignment`、`spacing`、`runAlignment`、`runSpacing`、`crossAxisAlignment`、`textDirection`、`verticalDirection`、`clipBehavior` |

`toWrap` 是 `style_gap.dart` 的缺口适配；其余三项来自 exui 1.0.11 的 `List<Widget>` 扩展。这四个列表方法均接受 key，完整传递已登记的原生参数。

## exui 基础补充

以下五项已选用并通过效果测试。

| 原生构造 | exui 方法 | 支持范围 |
| --- | --- | --- |
| Container | container | 原生全部参数，包含 Decoration、foregroundDecoration、transform、transformAlignment、key。 |
| ClipPath | clipPath | clipper、clipBehavior、key、child。 |
| IntrinsicWidth | intrinsicWidth / intrinsicWidthWith | 后者支持 stepWidth、stepHeight、key，前者为默认参数快捷调用。 |
| IntrinsicHeight | intrinsicHeight | key、child。 |
| Hero | hero | Object tag、createRectTween、flightShuttleBuilder、placeholderBuilder、transitionOnUserGestures、key。 |

## 动画对应

先调用需要动画的链式方法，最后调用 animate(duration, curve)。方法名与静态方法分别列出，效果沿用 Flutter 原生插值。可连续组合多个 animated 方法。

| 原能力的 animate 选项 | 新写法 |
| --- | --- |
| padding / paddingDirectional | animatedPadding(EdgeInsets / EdgeInsetsDirectional) |
| opacity | animatedOpacity(value, alwaysIncludeSemantics: ...) |
| alignment | animatedAlignment(alignment) |
| backgroundColor / backgroundImage / backgroundGradient | animatedDecoration(BoxDecoration(color / image / gradient: ...)) |
| backgroundLinearGradient / backgroundRadialGradient / backgroundSweepGradient | animatedDecoration(BoxDecoration(gradient: 对应 Gradient(...))) |
| backgroundBlendMode / borderRadius / borderRadiusDirectional / border / decorated / boxShadow | animatedDecoration(BoxDecoration(...), position: ...) |
| backgroundBlur | animatedBackgroundBlur(sigma) |
| clipRRect | animatedClipRRect(borderRadius: ..., clipper: ..., clipBehavior: ...) |
| neumorphism | neumorphism(..., animate: true) |
| constrained / width / height | animatedConstraints(BoxConstraints(...).tighten(width: ..., height: ...)) |
| rotate / scale / translate / transform | animatedTransform(transform: Matrix4..., origin: ..., alignment: ..., transformHitTests: ...) |
| overflow | animatedOverflow(...) |
| positioned / positionedDirectional | animatedPositioned(...) / animatedPositionedDirectional(...) |
| Text 样式、缩放与行数 | 修改目标 Text 后调用 animatedText() |
| Icon 大小与颜色 | 修改目标 Icon 后调用 animatedIcon() |

上述 animated 方法均接受 key。Text 动画保留 Text.rich，支持 TextStyle、maxLines、旧 textScaleFactor 与当前 TextScaler 过渡。回调、语义和内容采用当前目标值。

## 原生构造的适用条件

- 命名构造按各自原生语义使用，例如 Card.filled、Positioned.fill、SizedBox.shrink。
- 可空 child、显式 null child 和无 child 占位保留原生构造，链式接收者要求非空 Widget。
- Text、Text.rich、TextSpan 和 Icon 的构造用于创建内容，后续样式可连续使用链式方法。
- Visibility 的原生状态保留选项超出 exui visibleIf 的条件返回语义。
- ui/themes/ 与 ui/common/style/ 为主题和适配实现边界。

## lint 规则表

prefer_exui_chain 覆盖 28 个包装构造及 Row、Column、Stack、Wrap，共 32 项。包装条目为 Padding、DecoratedBox、Container、Center、Align、SizedBox、Expanded、Flexible、Positioned、SafeArea、Opacity、ClipRRect、ClipOval、ClipPath、ColoredBox、ConstrainedBox、FittedBox、IntrinsicWidth、IntrinsicHeight、Hero、GestureDetector、Offstage、AspectRatio、FractionallySizedBox、LimitedBox、Card、ClipRect、Transform。

解析元素必须来自 Flutter 或 material_ui。仅处理未命名构造，包装要求显式传入非空 Widget child，列表要求显式 children。key、Object Hero.tag、任意 Decoration 和方向边距均可链式表达，属于报告范围。Expanded 带 key 时使用 flex(key: ..., fit: FlexFit.tight)，原 expandedFlex 的可选位置参数保持兼容。

## 测试与完整性检查

- exui_mapping_test.dart 验证静态包装、全部 BoxDecoration 效果、布局、列表及文字方法。
- style_gap_test.dart 验证补充方法生成的原生组件及参数。
- style_contract_test.dart 验证 Text / Text.rich / TextSpan / Icon 的属性保留、真实手势回调与动画中间帧。
- style_coverage_test.dart 从本表提取 82 项必需能力，核对具体效果测试的 tags，再核对五项 exui 补充。删除对应测试或漏登记会失败。
- style_boundary_test.dart 验证扩展定义位置及样式库依赖边界。
- packages/style_lints 的规则单测验证作用域、元素来源及可空输入，挂载测试逐项验证 32 条原生写法报告、对应链式写法通过和退出码。

本地 exui 在 packages/exui 保留完整 1.0.11 上游实现与 LICENSE。定点修改为 Text / Icon 属性保留、包装 key、Padding 的 EdgeInsetsGeometry、Container 的完整 Decoration 与变换参数、Object Hero.tag、GestureDetector.onTapMove，以及 decoratedBoxDecoration 遗漏的 shape。实际验证见 docs/testing/。
