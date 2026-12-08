# Spec Delta

## Purpose

为 OASX 提供可移植的内置与用户主题管理，让用户可以通过经过校验的主题包切换外观、保存并导出自己的选择，避免无效素材或导入失败损坏当前可用主题。

## ADDED Requirements

### Requirement: 主题包结构

系统 SHALL 支持包含 theme.json 与引用素材的 ZIP，使用 palette、surfaces、typography、shapes、components、emptyState 六个可选分区；schema、id、name 必填。

#### Scenario: 最小包
- **WHEN** 导入仅包含必填元数据的合法主题包
- **THEN** 缺省字段使用应用默认值。

### Requirement: 完整模型与操作契约

系统 SHALL 保留 dsh-go 主题模型的元数据、六分区、颜色覆盖及双语文案类型，包括构造默认值、parse、toJson、copyWith、相等判断和 hashCode；ThemeColorOverrides SHALL 保留 int? ARGB 字段、tokenKeys、operator []、isEmpty 与 withToken。暂未使用的字段和方法不得删除。

#### Scenario: 修改与清除颜色覆盖
- **WHEN** 调用 withToken 替换颜色或以 null 清除覆盖
- **THEN** 返回新对象，其他字段及原对象保持不变；相同字段值的对象按值相等。

#### Scenario: 导入包含元数据的主题
- **WHEN** 合法主题包含 title、description、tags、author、license 或 source
- **THEN** 按 dsh-go 原规则解析和导出，不因当前界面未显示该信息而拒绝或丢弃。

### Requirement: 严格校验与安装

系统 SHALL 在安装前校验字段、范围、素材格式、路径和资源上限，拒绝未知字段、越界值、缺失素材及越界解压路径，并显示错误原因。

#### Scenario: 无效包
- **WHEN** 主题包含非法字段或素材
- **THEN** 拒绝安装且当前主题保持可用。

#### Scenario: 存储失败
- **WHEN** 校验通过但写入失败
- **THEN** 不切换到未安装完成的主题，并允许用户重新导入。

### Requirement: 内置主题与继承

系统 SHALL 提供默认玻璃及纸墨书卷、竹韵青瓷、极夜终端、落樱手账、琥珀咖啡馆；允许用户包继承内置主题，不允许继承其他用户包。

#### Scenario: 导出继承主题
- **WHEN** 用户导出继承内置主题的包
- **THEN** 展开继承后导出完整配置及引用素材，重新导入不依赖原安装。

#### Scenario: 双语文案继承
- **WHEN** 子主题以非空 zh／en 文案对象覆盖父主题文案
- **THEN** 按 dsh-go 规则整体替换该文案，不递归保留父主题的另一种语言。

### Requirement: 管理与持久化

系统 SHALL 支持导入、选择、删除用户主题和导出，并保存当前选择；不提供主题编辑器。

#### Scenario: 删除当前主题
- **WHEN** 用户删除正在使用的用户主题
- **THEN** 切回默认主题并更新持久化选择。

#### Scenario: 重启加载失败
- **WHEN** 保存的主题已缺失或损坏
- **THEN** 应用显示默认主题并提示原主题不可用，允许重新选择或导入。
