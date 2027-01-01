# 左上角动态 Logo

## Why

宽屏 AppBar 目前由菜单按钮切换菜单，桌面标题栏另外显示应用图标。用一个阿离 Logo 按钮承接这个入口，让用户从静止图案就能判断菜单状态，也能在点击时看到对应的变化。

## What Changes

- 在宽屏 AppBar 原有的左侧菜单入口显示阿离 Logo，复用现有菜单状态、点击行为和本地化提示。该入口已有相邻应用图标时，版面只保留一枚 Logo。
- 设计两张静态 PNG 和一条可双向播放的过渡，交付一张 GIF 用于设计评审。
- 本变更的交付范围是 AppBar 菜单按钮。启动器、启动屏和通用品牌标志见 [brand-mark](../brand-mark/proposal.md)，全身阿离小人属于后续独立设计。

## Capabilities

### New Capabilities

- `animated-logo`：定义左上角 Logo 的两个菜单状态、切换行为和图稿验收。

### Modified Capabilities

- 无。沿用现有菜单开关和导航状态。

## Impact

后续实现涉及宽屏 AppBar、共用标题栏的品牌图标呈现，以及按钮所需的图像和动效资源。桌面竖排、顶部横排均沿用现有菜单入口。
