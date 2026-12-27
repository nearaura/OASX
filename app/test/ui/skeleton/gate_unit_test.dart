import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/gate_facts.dart';

void main() {
  const newUser = GateFacts(onboardingDone: false, hasCredentials: false);
  const loggedOut = GateFacts(onboardingDone: true, hasCredentials: false);
  const ready = GateFacts(onboardingDone: true, hasCredentials: true);
  test('判定表使用字面量期望值覆盖事实组合与存储失败', () {
    final cases = <(GateFacts?, String, String)>[
      (null, '/storage-error', 'storage:failed'),
      (newUser, '/onboarding', 'onboarding:first-run'),
      (
        const GateFacts(onboardingDone: false, hasCredentials: true),
        '/onboarding',
        'onboarding:first-run',
      ),
      (loggedOut, '/login', 'login:no-credentials'),
      (ready, '/homeview', 'home:ready'),
    ];
    for (final (facts, path, reason) in cases) {
      final decision = decideAfterStorage(facts);
      expect((decision.path, decision.reason), (path, reason));
    }
    for (final (entry, path, reason) in [
      (EntryScreen.main, '/homeview', 'explicit:main'),
      (EntryScreen.onboarding, '/onboarding', 'explicit:onboarding'),
      (EntryScreen.login, '/login', 'explicit:login'),
    ]) {
      final decision = decideAfterStorage(newUser, initialScreen: entry);
      expect((decision.path, decision.reason), (path, reason));
    }
    final target = Uri.parse('/instances/X/overview?tab=log#latest');
    final linked = decideAfterStorage(
      newUser,
      target: target,
      initialScreen: EntryScreen.login,
    );
    expect(
      (linked.path, linked.reason),
      ('/instances/X/overview?tab=log#latest', 'link:/instances/X/overview'),
    );
    expect(decideAfterStorage(null, target: target).path, '/storage-error');
  });
}