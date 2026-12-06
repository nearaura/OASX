# `liquid_glass_widgets` 的 Agent 技能

此目录随 `liquid_glass_widgets` pub 软件包一起发布，是开发者使用此库时 AI Agent 指南的权威来源。

---

## 这是什么？

在使用 AI 进行快速编码或结对编程时，代码模型可能会臆造不存在的 API、不必要地用原始 `BackdropFilter` 重新实现 Widget，或违反 iOS 26 的液态玻璃规则（例如将折射玻璃控件嵌套在玻璃卡片中）。

**`liquid-glass-widgets` 技能**为 AI Agent 提供以下方面的完整上下文：
- 核心架构规则（例如“玻璃是托盘，而不是包装器”，以及不得嵌套折射控件）
- 设置与着色器初始化（`LiquidGlassWidgets.initialize()` 与 `LiquidGlassWidgets.wrap()`）
- 使用 `GlassScaffold` 的屏幕布局架构
- 完整的组件字典与替换指南
- 常见臆造内容及其正确替代方案
- 导航（`GlassTabBar.bottom`、`GlassAppBar`）、模态界面（`GlassModalSheet`）和控件的生产级模式

---

## 在自己的 Flutter 项目中安装（使用者）

运行 `flutter pub add liquid_glass_widgets` 后，技能目录会出现在 pub 缓存中。可以使用以下任一方法，在你的 AI 助手中启用此技能：

### Antigravity / Gemini CLI
```bash
mkdir -p .agents/skills/liquid-glass-widgets
curl -sSL https://raw.githubusercontent.com/sdegenaar/liquid_glass_widgets/main/skills/liquid-glass-widgets/SKILL.md \
  -o .agents/skills/liquid-glass-widgets/SKILL.md
```

### Claude Code
```bash
mkdir -p .claude/skills/liquid-glass-widgets
curl -sSL https://raw.githubusercontent.com/sdegenaar/liquid_glass_widgets/main/skills/liquid-glass-widgets/SKILL.md \
  -o .claude/skills/liquid-glass-widgets/SKILL.md
```

### Cursor IDE
创建 `.cursor/rules/liquid-glass.mdc` 并粘贴 `SKILL.md` 的内容，或者将以下内容添加到 `.cursorrules`：
```
# liquid_glass_widgets 规则
@https://raw.githubusercontent.com/sdegenaar/liquid_glass_widgets/main/skills/liquid-glass-widgets/SKILL.md
```

### GitHub Copilot / VS Code
将技能内容添加到项目中的 `.github/copilot-instructions.md`。

---

## 为此软件包做贡献（仓库贡献者）

如果你正在 `liquid_glass_widgets` 仓库内部工作，请参阅仓库根目录中的 [AGENTS.md](../AGENTS.md)，了解贡献者工作流程、测试命令以及着色器开发规则。
