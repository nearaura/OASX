import 'package:flutter_riverpod/flutter_riverpod.dart';

// 当前是否有模态浮层（对话框、底部弹层等 `PopupRoute`）盖在主界面上。根导航观察器在 `app.dart` 维护它：通知的前台迁移和求 star 提示共用同一信号，不各自猜路由状态。 见 docs/architecture.md
final modalOverlayProvider = NotifierProvider<ModalOverlay, bool>(
  ModalOverlay.new,
);

class ModalOverlay extends Notifier<bool> {
  @override
  bool build() => false;

  void update(bool visible) {
    if (state != visible) state = visible;
  }
}
