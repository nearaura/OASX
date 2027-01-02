# 旧 OASX → 新 args 兼容层

> 适用变更：`docs/openspec/changes/args/`。本文件是旧 OASX 参数数据与动作兼容的唯一说明；`proposal.md`、`design.md`、`catalog/components.md`、`specs/args/spec.md` 和 `tasks.md` 只引用本文件，不再重复旧类型映射。旧参数内容是 args 新模型的子集，不建立第二套参数模型、第二套视觉控件或第二套 schema 解析。

## 1. 决策

- 新 args 域只接受新 schema：`type` / `input` 是 OAS `oas/config/models/args.py` 的类型，`Option` / `Options` 读 `oneOf` / `items.oneOf`，分组通过 `$ref` / `$defs` 组合，当前值来自配置结果。
- 旧 OASX 的 `getScriptTask` 返回的 `{group: [ArgumentModel...]}`、`putScriptArg` 的 `script/task/group/argument/type/value`，以及触发器和执行器对这两个接口的调用，全部在边界层转换。
- 边界层的输出是正文 args 域本来就要读的新 JSON 或新动作，不做“旧类型也能被核心识别”的旁路。新 args 的 schema 解析、字段描述、分发、校验、控件、写回状态和测试不得出现旧类型名称或旧字段键。
- 旧页面和旧控件不迁移、不复用；旧 `app/lib-bak/` 只作格式对照。旧数据转换后走新控件，旧 `boolean` 因此显示为新 `Switch`，不是旧勾选框。
- 兼容层只做单向转换：旧 OASX → 新 args。新 args 不反向输出旧 schema 或旧写回参数。

## 2. 转换边界

落点：`app/lib/ui/args/args_legacy_compat.dart`。它只暴露纯 Dart 转换函数，不依赖 Widget、Riverpod、连接层或旧 `lib-bak` 代码；出现在 `ui/args` 根上的边界文件只被根页面/旧调用边界引用，核心四个子目录不引用它。

| 旧入口 | 兼容入口 | 新边界之后 |
|---|---|---|
| `ApiClient.getScriptTask(script, task)` 的返回 | `legacyArgsToNewFixture(task, groups)` → 新 schema 与 values（内存中的 `ArgsFixture`） | 新 schema 描述、`ArgsFixture` 和任务主区 |
| `ApiClient.putScriptArg(script, task, group, argument, type, value)` | `legacyPutScriptArgToAction(...)` → 新动作 JSON | `ConfigArg.set` 客户端 |
| 旧触发器/执行器或重置入口的旧动作参数 | `legacyArgsActionToNewAction(...)` → 新动作 JSON | `ConfigArg` 的 `set` / `reset` / `group_reset` |
| 旧 schema 元数据 | `legacyArgsToNewFixture` 内转换 | 新字段描述、新控件和两个夹具 mainarea |

兼容层不得把旧 `type`、旧 `type` 别名、`enumEnum`、`minimum`、`maximum`、`defaultValue`、旧 `name` 或旧 `script` 传给新边界之后的代码。旧 `script` 在旧调用里用于定位脚本；新连接已经带当前脚本上下文，动作 JSON 不带 `script`。

## 3. 旧 schema 与值 → 新 schema / data

### 3.1 旧返回形状

```json
{
  "group": [
    {
      "name": "input_int",
      "type": "integer",
      "value": 18,
      "description": "示例说明",
      "enumEnum": [],
      "minimum": 0,
      "maximum": 150,
      "defaultValue": 18
    }
  ]
}
```

### 3.2 转换后的新 schema 与 data

兼容层产出新 schema 和 values 两部分；OASX 的 `ArgsFixture` 在内存中同时持有 schema、version/task 元数据、values 和 cards。文件层面与 OAS 新夹具一致，但在资产目录中仍按来源分开：`assets/fixtures/args/solana/` 放 OAS 的 `args_schema.json` / `args_data.json`，`assets/fixtures/args/legacy/args_legacy.json` 放本地旧 OASX 形状夹具（旧数据没有 `cards`）；旧数据转换结果不写回新 OAS 夹具目录：

```json
{
  "type": "object",
  "properties": {
    "group": {
      "type": "object",
      "title": "group",
      "properties": {
        "input_int": {
          "type": "Input",
          "input": "int",
          "title": "input_int",
          "description": "示例说明",
          "minimum": 0,
          "maximum": 150,
          "default": 18
        }
      }
    }
  }
}
```

```json
{
  "version": 1,
  "task": "DebugTask",
  "values": {
    "DebugTask": {
      "group": {
        "input_int": 18
      }
    }
  }
}
```

旧数据里没有分组/字段顺序之外的展示元数据时，分组用旧组名作为 `title`，字段用旧 `name` 作为 `title`；旧 `value` 只进入 `values`，不能覆盖 `default`。旧 `enumEnum` 转成 `oneOf`（多选转成 `items.oneOf`），成员标题只用成员值，不伪造 `description` / `icon`。旧 `minimum` / `maximum` 转成新约束键；旧 `defaultValue` 转成新 `default`。旧数据没有 `required`、`hide`、`depends`、`readOnly`、`writeOnly` 时，新字段按缺省处理，不补假元数据。

### 3.3 旧类型映射

此表只用于兼容层输出新 `type` / `input`，不是组件清单，也不代表核心解析器认识旧名称。

| 旧 `type` | 旧别名 | 新 `type` | 新 `input` |
|---|---|---|---|
| `boolean` | `bool` | `Switch` | — |
| `string` | `str` | `Input` | `str` |
| `multi_line` | `text` | `InputArea` | `str` |
| `integer` | `int` | `Input` | `int` |
| `number` | `float` / `double` | `Input` | `float` |
| `enum` | `enmu` | `Option` | — |
| 多选枚举（旧扩展） | `multi_enum` / `options` | `Options` | — |
| `date_time` | `datetime` | `DateTime` | — |
| `time_delta` | `timedelta` | `TimeDelta` | — |
| `time` | — | `Time` | — |
| `secret_str` | — | `Input` | `secret_str` |
| `file` | — | `Input` | `file` |
| `path` | — | `Input` | `path` |

旧服务端若已经返回新类型（`Input`、`InputArea`、`Slider`、`Switch`、`Button`、`Option`、`Options`、`Time`、`TimeDelta`、`DateTime`、`Cron`），兼容层按新类型透传，`input` 一并保留。旧数据没有的新类型不凭空补值。

### 3.4 旧值是字符串时的归一

旧写回接口的 `types` 是查询参数，旧值可能以字符串到达；旧 `getScriptTask` 返回值也可能把数值/布尔写成字符串。兼容层对夹具值和写回动作值都按旧类型归一，失败时保留原值交给新服务端做最终校验，不静默丢弃：

- `boolean`：`true` / `false` 字符串转 bool，数字按非零转 bool。
- `integer`：字符串整数转 int；`number` 的整数形式也转 int。
- `number` / `float`：字符串数字转 double；其它数字转 double。
- 字符串、枚举、日期、时间、时间差：保持字符串。
- 旧类型未知或缺失：保留原值，新动作仍不带旧 `type`。

### 3.5 不兼容的内容

旧返回里没有新 `Option` / `Options` 成员元数据，合成成员只有 `const` 和 `title`。旧返回没有分组 `description` / `icon`、没有 `$defs` / `$ref`、没有动态分组管理动作、没有 `depends` 条件；这些只能来自新 OAS schema/data，兼容层不猜测、不补造。新 OAS `args_data.json` 中的 `cards` 由 OAS 侧生成；旧数据转换结果不带 `cards`。

## 4. 旧动作与触发/执行 → 新动作

### 4.1 新动作 JSON

新 args 域对数据接口的动作使用统一 JSON；字段名与 `ConfigArg` 的参数对应，不再携带旧 `script` / `type`。本变更由假数据接口承接，真实 `ConfigArg` 和网络接入后续处理。

| `op` | JSON 字段 | `ConfigArg` 动作 |
|---|---|---|
| `set` | `task`、`group`、`arg`、`value` | `set(task, group, arg, value)` |
| `reset` | `task`、`group`、`arg` | `reset(task, group, arg)` |
| `group_reset` | `task`、`group` | `group_reset(task, group)` |

示例：

```json
{"op": "set", "task": "DebugTask", "group": "group", "arg": "input_int", "value": 18}
```

新动作的 `value` 使用新控件产出的已校验值。连接层只按 `op` 调对应动作，不再解释旧类型。

### 4.2 旧 `putScriptArg` 到 `set`

旧调用：

```dart
api.putScriptArg(script, task, group, argument, type, value);
```

转换后：

```json
{"op": "set", "task": "DebugTask", "group": "group", "arg": "input_int", "value": 18}
```

旧 `type` 只参与值归一，不进入新动作；旧 `script` 丢弃，因为新动作在当前连接/脚本上下文内。旧 `argument` 统一变成新动作的 `arg`。

### 4.3 旧字段／分组重置动作

旧触发器、执行器的字段或分组重置请求由兼容层按同一入口识别：

| 旧动作参数 | 新动作 |
|---|---|
| `op: "reset"` + `task/group/argument` | `{"op":"reset","task":...,"group":...,"arg":...}` |
| `op: "group_reset"` + `task/group` | `{"op":"group_reset","task":...,"group":...}` |
| `op: "set"` + `task/group/argument/type/value` | 4.2 的 `set` |

旧调用若没有 `op` 但有 `value`，按 `set` 处理。旧调用若既没有 `op` 也没有可识别字段，兼容层直接抛出格式错误，不生成猜测动作。旧 API 目前只确认 `getScriptTask` / `putScriptArg`；其余旧重置入口在接入时复用此表，不另写一套转换。

### 4.4 触发与执行

旧触发器/执行器必须在调用新数据接口之前完成转换：

1. 读取任务参数时，`getScriptTask` 的结果先变成新 schema 与 values，再交给新 schema 解析。
2. 写参数、重置字段或重置分组时，先变成上面的新动作 JSON，再交给新动作接口；当前由假数据接口承接，真实 `ConfigArg` 后续接入。
3. 数据接口回显仍按新协议处理：新 `ArgsTaskController` 合并返回的值，迟到的旧版本不得覆盖更新的本地草稿；`post_edit` 只合并新协议提供的字段。
4. 新数据接口、新控件和新状态层不接触旧类型；任何旧格式都不得绕过兼容层。

## 5. 夹具卡片仅供展示

新 OAS 夹具的 `cards` 只展示 `title` / `description` / `icon` / `tasks`，不驱动任务或卡片重置。兼容层不转换 `card_reset`，只支持字段与分组重置。

## 6. 文件、测试与验收

- `app/lib/ui/args/args_legacy_compat.dart`：旧 schema/值/动作转换；旧类型名称只允许出现在兼容层和它的测试数据里。核心四个子目录不引用它。
- `app/assets/fixtures/args/legacy/args_legacy.json`：本地旧 OASX 响应形状的夹具，只供旧版兼容 mainarea 和转换测试使用，不来自 OAS 产物；它与 `solana/` 下的新 OAS 产物分目录存放。
- `app/test/ui/args/args_legacy_compat_test.dart`：覆盖旧类型全表、旧约束/枚举/默认值、旧值和动作归一、直接交给核心时旧类型落到未知控件；测试随兼容层从 `state/args` 移出。
- `app/lib/state/args/args_schema.dart`：只做新 schema 解析；移除了旧类型转换后，核心对旧类型按未知字段处理。
- `app/test/state/args/args_fixture_test.dart`、`app/test/ui/args/args_field_dispatch_test.dart`、`args_field_dispatch_widget_test.dart`：验证两个夹具文件、18 个控件组合、`array`/嵌套对象未知降级、动态分组地址和未知降级。
- `app/test/state/args/args_sync_controller_test.dart`、`app/test/ui/args/args_fixture_view_unit_test.dart`、`args_fixture_view_widget_test.dart`：验证回显顺序、字段重置和分组重置；`args_legacy_fixture_view_*_test.dart` 验证旧版兼容 mainarea 使用同一任务主区和本地夹具。
- 验收条件：核心目录不含旧类型分支；旧数据经兼容层后能渲染为对应新控件；旧 `set` 动作输出新 `set`；夹具卡片没有重置入口，兼容动作拒绝 `card_reset`；旧 `boolean` 不产生新控件树中的旧勾选框。

## 7. 迁移与移除

- 旧的 `app/lib-bak/controller/args/`、`app/lib-bak/views/args/` 只作格式参考；新实现不得 import。
- 运行期参数页、触发器和执行器只保留一个边界转换调用；新增旧格式时先改本文件和兼容层测试，再接入调用方。
- 旧参数页完全由 `ui/args/` 取代后，不保留旧控件兼容行；兼容层不依赖页面存在。
- 本文件不替代 `design.md` 的新 schema 描述、`catalog/components.md` 的新组件清单或 `specs/args/spec.md` 的新行为要求；它只回答旧 OASX 数据如何进入新 args。
