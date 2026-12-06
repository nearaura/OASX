enum EntryScreen { main, setup, login }

abstract final class RootGate {
  static EntryScreen resolve(EntryScreen? initialScreen) {
    return initialScreen ??
        switch (const String.fromEnvironment('OASX_LAYOUT_ENTRY')) {
          'setup' => EntryScreen.setup,
          'login' || 'disconnected' => EntryScreen.login,
          _ => EntryScreen.main,
        };
  }
}
