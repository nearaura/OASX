import 'package:flutter/material.dart';

const _panelCount = 3;

class OverviewPage extends StatelessWidget {
  const OverviewPage({
    super.key,
    required this.narrow,
    required this.panel,
    required this.onPanelChanged,
    required this.running,
    required this.onToggle,
  });

  final bool narrow;
  final int panel;
  final ValueChanged<int> onPanelChanged;
  final bool running;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final panels = <Widget>[
      _Panel(
        title: '当前运行与队列',
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(running ? Icons.play_circle : Icons.pause_circle),
            title: const Text('日常任务'),
            subtitle: Text(running ? '运行中 · 演示实例' : '已停止 · 演示实例'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: onToggle,
              icon: Icon(running ? Icons.stop : Icons.play_arrow),
              label: Text(running ? '停止' : '启动'),
            ),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.schedule),
            title: Text('队列'),
            subtitle: Text('庭院巡查 · 等待中'),
          ),
        ],
      ),
      const _Panel(
        title: '实时画面',
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.videocam_off_outlined, size: 32),
                  SizedBox(height: 8),
                  Text('无画面信号'),
                ],
              ),
            ),
          ),
        ],
      ),
      _Panel(
        title: '实时日志',
        children: [
          Text(
            running ? '12:00:00  日常任务运行中' : '12:00:00  日常任务已停止',
            style: const TextStyle(fontFamily: 'monospace'),
          ),
        ],
      ),
    ];
    if (narrow) {
      return _PanelPager(
        initialPanel: panel,
        onChanged: onPanelChanged,
        panels: panels,
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: panels[0]),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: [panels[1], const SizedBox(height: 16), panels[2]],
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelPager extends StatefulWidget {
  const _PanelPager({
    required this.initialPanel,
    required this.onChanged,
    required this.panels,
  });

  final int initialPanel;
  final ValueChanged<int> onChanged;
  final List<Widget> panels;

  @override
  State<_PanelPager> createState() => _PanelPagerState();
}

class _PanelPagerState extends State<_PanelPager> {
  late final PageController _controller = PageController(
    initialPage: widget.initialPanel,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _panelCount; i++)
              Semantics(
                selected: i == widget.initialPanel,
                child: IconButton(
                  tooltip: '面板 ${i + 1} / $_panelCount',
                  onPressed: () => _controller.jumpToPage(i),
                  icon: Icon(
                    Icons.circle,
                    size: 8,
                    color: i == widget.initialPanel
                        ? colors.primary
                        : colors.outlineVariant,
                  ),
                ),
              ),
          ],
        ),
        Expanded(
          child: PageView.builder(
            key: const ValueKey('overview-panels'),
            controller: _controller,
            onPageChanged: widget.onChanged,
            itemCount: widget.panels.length,
            itemBuilder: (context, index) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: widget.panels[index],
            ),
          ),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}
