import 'package:mix/mix.dart';
import '../tokens.dart';

final panelStyle = BoxStyler()
    .color(AppTokens.card())
    .borderRadius(.all(AppTokens.cardRadius()))
    .border(.all(.color(AppTokens.border()).width(AppTokens.borderWidth())))
    .decoration(
      BoxDecorationMix.create(boxShadow: Prop.token(AppTokens.shadows)),
    );
final panelTitleStyle = TextStyler().style(AppTokens.title.mix());
