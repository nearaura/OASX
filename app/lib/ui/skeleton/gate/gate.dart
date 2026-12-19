enum EntryScreen { main, setup, login }

final class GateFacts {
  const GateFacts({required this.onboardingDone, required this.hasCredentials});

  final bool onboardingDone;
  final bool hasCredentials;
}

final class GateDecision {
  const GateDecision(this.path, this.reason);

  final String path;
  final String reason;
}

GateDecision decideAfterStorage(
  GateFacts? facts, {
  Uri? target,
  EntryScreen? initialScreen,
}) {
  if (facts == null) {
    return const GateDecision('/storage-error', 'storage:failed');
  }
  if (target != null) {
    return GateDecision(target.toString(), 'link:${target.path}');
  }
  final explicit =
      initialScreen ??
      switch (const String.fromEnvironment('OASX_LAYOUT_ENTRY')) {
        'main' => EntryScreen.main,
        'setup' => EntryScreen.setup,
        'login' || 'disconnected' => EntryScreen.login,
        _ => null,
      };
  if (explicit != null) {
    return switch (explicit) {
      EntryScreen.main => const GateDecision('/homeview', 'explicit:main'),
      EntryScreen.setup => const GateDecision('/setup', 'explicit:setup'),
      EntryScreen.login => const GateDecision('/login', 'explicit:login'),
    };
  }
  if (!facts.onboardingDone) {
    return const GateDecision('/setup', 'setup:first-run');
  }
  if (!facts.hasCredentials) {
    return const GateDecision('/login', 'login:no-credentials');
  }
  return const GateDecision('/homeview', 'home:ready');
}
