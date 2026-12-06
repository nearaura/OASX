import 'package:mix/mix.dart';
import '../tokens.dart';

BoxStyler contentStyle(String role) => BoxStyler()
    .color(AppTokens.colors[role]!())
    .borderRadius(.all(AppTokens.chatRadius()))
    .padding(.all(AppTokens.contentPadding()));
final readingStyle = TextStyler().style(AppTokens.reading.mix());
final codeTextStyle = TextStyler().style(AppTokens.code.mix());
