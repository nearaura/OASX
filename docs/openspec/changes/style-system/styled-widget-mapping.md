# styled_widget → exui 映射表

本表逐项盘点 `styled_widget 0.4.1` 的公开链式 API（Widget 49 项、Text 16 项、TextSpan 12 项、Icon 2 项、List 4 项），并给出锁定版 `exui 1.0.11` 的等价写法。优先使用 `package:exui/exui.dart` 已有方法；exui 缺失的效果只在 `app/lib/ui/common/style/style_gap.dart` 补最小适配；两者都无法等价表达时保留原生 Flutter 组件，不重复实现能力。

## Widget（`StyledWidget on Widget`）

| styled_widget | 新写法 | 说明 |
| --- | --- | --- |
| `animate(duration, curve)` | 保留 Flutter `Animated*` 组件 | styled_widget 的继承式动画模型无等价 API；动画参数不能由 exui 表达。当前无调用点。 |
| `parent(fn)` | `parent(fn)`（gap） | 只是把当前 widget 交给父构造器。 |
| `padding(all/horizontal/vertical/top/bottom/left/right)` | `padding` / `paddingAll` / `paddingSymmetric` / `paddingOnly` | exui 只接受 `EdgeInsets`；带 `animate: true` 时保留 `AnimatedPadding`。 |
| `paddingDirectional` | `paddingDirectional(...)`（gap） | exui 的 padding 不接受 `EdgeInsetsDirectional`。 |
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
| `gestures(...)` | `gestureDetector(...)` | 回调并集相同；`onTapChange` 无等价回调，需要时保留 `GestureDetector`。 |
| `aspectRatio(aspectRatio)` | `aspectRatio(...)`（gap） | exui 无 AspectRatio。 |
| `center(widthFactor/heightFactor)` | `center(...)` | 参数同名。 |
| `fittedBox(fit, alignment)` | `fittedBox(fit: ..., alignment: ...)` | 参数同名。 |
| `fractionallySizedBox(...)` | `fractionallySizedBox(...)`（gap） | exui 无 FractionallySizedBox。 |
| `card(...)` | `card(...)`（gap） | exui 无 Card。 |
| `limitedBox(...)` | `limitedBox(...)`（gap） | exui 无 LimitedBox。 |

## Text（`StyledText on Text`）

exui 的文字方法每次都会重建 `Text`，只保留 `data` 和本次传入的字段（`style` 以当前 `style` 为基础合并），不会保留 `textAlign`、`maxLines` 等其他属性。因此：

- 只有 `data` + `style` 的 `Text` 才能迁移，且必须用一次 `styled(...)` 完成全部样式；
- 带非样式属性或使用 `Text.rich` 的 `Text` 保留原生构造，不链式改造。

| styled_widget | 新写法 |
| --- | --- |
| `textStyle(style)` | `styled(color:, fontSize:, ...)`，逐字段传入 |
| `textScale(factor)` | `withTextScaler(TextScaler.linear(factor))` |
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

exui 不提供 `TextSpan` 扩展，且 span 树不是 widget 树。`textStyle`、`bold`、`italic`、`fontWeight`、`fontSize`、`fontFamily`、`letterSpacing`、`wordSpacing`、`textShadow`、`textElevation`、`textColor`、`textBaseline` 均保留原生 `TextSpan`/`TextStyle` 写法（`TextSpan.copyWith` 已覆盖同义能力），不新增适配，避免重复实现 styled_widget。

## Icon（`StyledIcon on Icon`）

| styled_widget | 新写法 |
| --- | --- |
| `iconSize(size)` | `withSize(size)`（Icon）或 `iconSized(size)`（IconData） |
| `iconColor(color)` | `withColor(color)`（Icon）或 `iconColored(color)`（IconData） |

## List（`StyledList on List<Widget>`）

| styled_widget | 新写法 |
| --- | --- |
| `toColumn(...)` | `column(...)` |
| `toRow(...)` | `row(...)` |
| `toStack(...)` | `stack(...)` |
| `toWrap(...)` | `toWrap(...)`（gap） |

## 保留原生构造的用法

- 带 `key` 的包装：exui 方法不接受 `key`，保留原组件（`Padding`、`DecoratedBox` 等）。
- `SizedBox` 纯占位（无 `child`）：保留原写法，lint 不报告。
- `Padding` 使用非 `EdgeInsets` 参数、`GestureDetector` 需要 `key` 或 exui 未覆盖的回调组合：保留原组件。
- `Text.rich`、带 `textAlign`/`maxLines`/`semanticsLabel` 等属性的 `Text`：保留原生构造。
- `ClipRect`、`AspectRatio`、`Transform` 等 exui 缺口由 `style_gap.dart` 补齐；`ui/themes/` 的主题实现可保留原生写法。

## 验证

- `app/test/ui/common/style/exui_mapping_test.dart`：链式顺序、参数、文字属性。
- `app/test/ui/common/style/style_gap_test.dart`：每个缺口适配生成的 Flutter widget 与参数。
- `app/test/arch/style_boundary_test.dart`：扩展定义位置与样式库依赖边界。
- `packages/style_lints`：`prefer_exui_chain` 正反例与挂载测试。

## 现状

- 本仓库当前没有 Text 样式、TextSpan 或 nimate 的调用点；这些行按上面的限制保留原生写法，未强制改造。
- exui 已覆盖的包装（Padding、DecoratedBox、Center、Align、SizedBox、Expanded、Flexible、Positioned、SafeArea、ConstrainedBox、ColoredBox、Opacity、ClipRRect、ClipOval、GestureDetector）已迁移；带 key 的包装保留原生。
- lint 只登记语义已验证的构造器；新增映射时必须同时补等价测试与登记。