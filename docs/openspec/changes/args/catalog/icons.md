# 参数选项图标

> 状态：OAS schema 已有成员 `icon`；OASX 已支持命名图标和首批 Emoji Shortcode。本文只说明图标契约，不另建组件清单。

## 1. OAS 数据从哪里来

OAS `solana` 的 `OptionItem` 已支持可选的字符串 `icon`，不是新增一个 schema 键。单选在 `oneOf[*].icon`，多选在 `items.oneOf[*].icon`；顶层字段自己的 `icon` 和成员图标是两回事。OAS 的 `show/debug_models.py` 单选样例和 `show/options.py` 多选示例都定义了带 `icon='fire'` 的成员。当前 OASX 同步的 `DebugTask` 夹具已有单选成员图标，多选成员目前没有图标；展示页在内存中补充命名图标、Emoji 和无图标的可见示例，保留原来的隐藏项，不改同步产物。

## 2. 第一批支持的写法

| 写法 | 显示规则 | 例子 |
|---|---|---|
| 命名图标 `name` | 复用 OASX 的本地图标映射，沿用主题图标的尺寸和颜色。沿用下列已有名称，并支持 OAS 样例实际使用的 `fire`。 | `"icon": "fire"` 显示应用的火焰图标；`"icon": "number"` 显示数字图标 |
| Emoji Shortcode `:name:` | 整个 `icon` 字符串是一个已知短码时，从本地词表映射为 Unicode Emoji。这里只处理成员的 `icon`，不扫描标题、说明或参数值。 | `"icon": ":fire:"` → 🔥，`:star:` → ⭐，`:sparkles:` → ✨，`:warning:` → ⚠️ |
| 没有或不支持的图标 | 字段未提供、为空、不是字符串、名称或短码未知时，只显示选项文字，不占位，也不把原始图标字符串当成文字展示。 | 未提供 `icon`、`"icon": ":not_in_catalog:"` |

已有命名映射：`align-left`、`calendar`、`calendar-clock`、`clock`、`decimal`、`file`、`folder`、`hand-pointer`、`list`、`list-check`、`lock`、`number`、`priority`、`settings`、`sliders`、`tag`、`text`、`timer`、`toggle`。OASX 的支持范围以本地映射为准，不承诺识别所有上游图标名或所有网站的短码；本轮不支持远程图标、图片路径或任意 SVG，也不改变分组及字段标题图标的语法。

一个单选成员示例（多选放在 `items.oneOf` 内，成员形状相同）：

```json
{
  "type": "Option",
  "oneOf": [
    {"const": "high", "title": "高优先级", "icon": ":fire:"},
    {"const": "normal", "title": "普通优先级"}
  ]
}
```

## 3. 显示与验收

- **单选**：下拉列表的每项在文字前显示自己的图标；收起时回显当前可见项的图标与文字。尾部展开箭头与选中高亮继续按[视觉设计 §6.2](../design.md)处理，图标不替代选中状态。
- **多选**：在每个标签的文字前显示该成员自己的图标；选中由标签的主题色状态表示，并有短时过渡，不附加对勾；成员图标不随选中切换。无图标的标签不占图标空间。
- 同组可以混排命名图标、Emoji、有未知图标以及无图标选项。隐藏项连同图标一起隐藏；禁用规则不变。图标仅用于展示，写回仍使用 `const` 的原始值和类型。
