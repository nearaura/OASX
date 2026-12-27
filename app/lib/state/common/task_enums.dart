// 任务域的纯枚举：state/tasks 与 ui/common 的图标映射共用，避免 common 反向依赖业务状态。 见 docs/architecture.md
enum TaskDeviceType { emulator, phone }

enum TaskDeviceBrand { mumu, onmyoji, ldplayer, unset }

enum TaskTemplateIcon {
  play,
  replay,
  jobs,
  riskWarning,
  configure,
  plugin,
  pluginInventory,
  sidebar,
  menu,
  refresh,
}
