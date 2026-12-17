import 'autostart_client.dart';

/// Web 没有注册表，也没有对应能力。
AutostartClient createAutostartClient() => const UnsupportedAutostartClient();
