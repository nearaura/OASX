import 'package:mix/mix.dart';

abstract final class AppTokens {
  static final colors = <String, ColorToken>{
    for (final role in [
      'userBubble',
      'onUserBubble',
      'assistantBubble',
      'onAssistantBubble',
      'codeWellBg',
      'codeWellHeader',
      'codeWellFg',
      'composerFill',
      'composerBorder',
      'sendButton',
      'onSendButton',
      'success',
      'warning',
      'danger',
      'info',
      'hairline',
    ])
      role: ColorToken(role),
  };
  static const reading = TextStyleToken('reading');
  static const code = TextStyleToken('code');
  static const chatRadius = RadiusToken('chat.radius');
  static const surface = ColorToken('surface');
  static const text = ColorToken('onSurface');
  static const secondaryText = ColorToken('onSurfaceVariant');
  static const primary = ColorToken('primary');
  static const card = ColorToken('cardFill');
  static const border = ColorToken('outline');
  static const borderWidth = DoubleToken('surface.borderWidth');
  static const shadows = BoxShadowToken('surface.shadows');
  static const cardRadius = RadiusToken('legacy.cardRadius');
  static const contentPadding = SpaceToken('legacy.contentPadding');
  static const title = TextStyleToken('legacy.titleMedium');
  static const body = TextStyleToken('legacy.bodyMedium');
}
