import 'package:flutter/painting.dart';

// 中控台实例的 UI 展示投影。 见 docs/openspec/changes/control-console/design.md
class ConsoleInstance {
  const ConsoleInstance({
    required this.id,
    required this.connected,
    required this.currentTaskKey,
    required this.queueCount,
    required this.device,
    required this.deviceAddress,
    required this.region,
    required this.previewAlignment,
    required this.lastFrameAt,
  });

  final String id;
  final bool connected;
  final String? currentTaskKey;
  final int queueCount;
  final String device;
  final String deviceAddress;
  final String region;
  final Alignment previewAlignment;
  final String? lastFrameAt;
}
