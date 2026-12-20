import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/component/risk_notice.dart';
import 'package:oasx/ui/common/component/third_party_licenses.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/interaction/ui_trace.dart';

@RoutePage(name: 'ComponentGalleryRiskRoute')
class ComponentRiskView extends StatefulWidget {
  const ComponentRiskView({super.key});

  static const path = 'componentriskview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_risk',
      label: '风险与系统',
      title: '风险与系统',
    ),
  };

  @override
  State<ComponentRiskView> createState() => _ComponentRiskViewState();
}

class _ComponentRiskViewState extends State<ComponentRiskView> {
  final _silenced = <String>{};
  var _silence = true;
  String? _result;

  static const _medium = RiskNotice(
    id: 'demo.auto-review',
    level: RiskLevel.medium,
    title: '自动审查？',
    body: '动作照常执行，模型会先检查每一步；不满意可以随时改回来。',
    action: '改为自动审查',
  );

  static const _high = RiskNotice(
    id: 'demo.full-access',
    level: RiskLevel.high,
    title: '完全权限？',
    body: 'AI 执行的命令不再逐条询问，会直接在你的电脑上运行。',
    action: '允许完全权限',
  );

  Future<void> _ask(RiskNotice notice) async {
    final proceed = await confirmRisk(
      context,
      notice,
      isSilenced: _silenced.contains,
      silence: (id) => _silenced.add(id),
      onAsk: () => setState(() => _result = '打开「问 AI」'),
    );
    if (!mounted) return;
    setState(() => _result = proceed ? '已允许' : '已取消');
  }

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: '风险与系统',
    intro: '放宽权限或交出隐私前的确认、许可页入口,以及可开关的 UI 追踪。',
    sections: [
      ComponentShowcaseSection(
        title: 'confirmRisk / RiskNoticeSheet',
        note: 'high 的主键用危险色;medium 默认勾着「不再提示」,取消即不记。',
        children: [
          [
            FilledButton.tonal(
              onPressed: () => _ask(_high),
              child: const Text('每次确认'),
            ),
            FilledButton.tonal(
              onPressed: () => _ask(_medium),
              child: Text(
                _silenced.contains(_medium.id) ? '首次确认(已不再提示)' : '首次确认',
              ),
            ),
          ].row(spacing: 8),
          if (_result case final result?)
            Text(result, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      ComponentShowcaseSection(
        title: 'SilenceToggle',
        note: '勾选框的可点范围是整行,方框在弹层 20 的内容边上。',
        children: [
          SilenceToggle(
            value: _silence,
            onChanged: (value) => setState(() => _silence = value),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'RiskChoice',
        note: '弹层弹出三种结果:直接继续、勾着「不再提示」继续、去问 AI;× 返回空。',
        children: [
          for (final choice in RiskChoice.values)
            ComponentStateRow(
              label: choice.name,
              child: Text(switch (choice) {
                RiskChoice.proceed => '继续',
                RiskChoice.proceedSilenced => '继续且不再提示',
                RiskChoice.ask => '问 AI',
              }, style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'registerThirdPartyLicenses',
        note: '启动时登记一次;这里的入口就是设置里「开源许可」看到的同一页。',
        children: [
          FilledButton.tonal(
            onPressed: () {
              registerThirdPartyLicenses();
              showLicensePage(
                context: context,
                applicationName: 'OASX',
                applicationVersion: '组件展示',
              );
            },
            child: const Text('打开许可页'),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'UiTrace / uiTrace',
        note: '只在 debug 且显式打开时打点;关闭时不多一个渲染对象,也不监听通知。',
        children: [
          UiTrace(
            scope: 'component_gallery',
            child: Text(
              '这一块被 UiTrace 包住;默认关闭,打开后布局与滚动会打点。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          FilledButton.tonal(
            onPressed: () =>
                uiTrace('component_gallery', 'tap', {'result': 'ok'}),
            child: const Text('打一个点'),
          ),
        ],
      ),
    ],
  );
}
