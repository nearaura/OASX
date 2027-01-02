import 'package:flutter/painting.dart';
import 'package:oasx/state/console/console_instance.dart';

// 临时 UI 夹具，接入真实实例数据前删除。 见 docs/openspec/changes/control-console/design.md
const consoleMockInstances = <ConsoleInstance>[
  ConsoleInstance(
    id: 'oas1',
    connected: true,
    currentTaskKey: 'taskDaily',
    queueCount: 2,
    device: 'MuMu Player 12',
    deviceAddress: '127.0.0.1:16384',
    region: 'CN',
    previewAlignment: Alignment.centerLeft,
    lastFrameAt: '14:32:08',
  ),
  ConsoleInstance(
    id: 'oas2',
    connected: true,
    currentTaskKey: 'taskDispatch',
    queueCount: 0,
    device: 'MuMu Player 12',
    deviceAddress: '127.0.0.1:16416',
    region: 'CN',
    previewAlignment: Alignment.centerRight,
    lastFrameAt: '14:32:05',
  ),
  ConsoleInstance(
    id: 'oas3',
    connected: true,
    currentTaskKey: 'taskExplore',
    queueCount: 5,
    device: 'LDPlayer 9',
    deviceAddress: '127.0.0.1:5555',
    region: 'JP',
    previewAlignment: Alignment.bottomCenter,
    lastFrameAt: '14:31:59',
  ),
  ConsoleInstance(
    id: 'oas4',
    connected: false,
    currentTaskKey: null,
    queueCount: 0,
    device: 'MuMu Player 12',
    deviceAddress: '127.0.0.1:16448',
    region: 'CN',
    previewAlignment: Alignment.center,
    lastFrameAt: null,
  ),
];
