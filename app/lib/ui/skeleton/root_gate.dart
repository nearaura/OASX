enum EntryScreen { main, setup, disconnected }

abstract final class RootGate {
  static EntryScreen resolve(EntryScreen? initialScreen) {
    return initialScreen ??
        switch (const String.fromEnvironment('OASX_LAYOUT_ENTRY')) {
          'setup' => EntryScreen.setup,
          'disconnected' => EntryScreen.disconnected,
          _ => EntryScreen.main,
        };
  }
}
