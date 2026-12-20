// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:auto_route/auto_route.dart' as _i17;
import 'package:flutter/material.dart' as _i18;
import 'package:oasx/ui/common/navigator/menu_view.dart' as _i7;
import 'package:oasx/ui/config/args_view.dart' as _i2;
import 'package:oasx/ui/connection/login_page.dart' as _i6;
import 'package:oasx/ui/home/home_view.dart' as _i5;
import 'package:oasx/ui/home/notification_test_view.dart' as _i8;
import 'package:oasx/ui/home/tool_view.dart' as _i15;
import 'package:oasx/ui/home/updater_view.dart' as _i16;
import 'package:oasx/ui/notifications/notifications_view.dart' as _i9;
import 'package:oasx/ui/onboarding/onboarding_page.dart' as _i10;
import 'package:oasx/ui/overview/overview_view.dart' as _i11;
import 'package:oasx/ui/settings/appearance_page.dart' as _i1;
import 'package:oasx/ui/settings/connection_settings_page.dart' as _i3;
import 'package:oasx/ui/settings/settings_view.dart' as _i12;
import 'package:oasx/ui/skeleton/gate/gate.dart' as _i19;
import 'package:oasx/ui/skeleton/gate/gate_page.dart' as _i4;
import 'package:oasx/ui/skeleton/gate/storage_error_page.dart' as _i14;
import 'package:oasx/ui/skeleton/skeleton.dart' as _i13;

/// generated route for
/// [_i1.AppearancePage]
class AppearanceRoute extends _i17.PageRouteInfo<void> {
  const AppearanceRoute({List<_i17.PageRouteInfo>? children})
    : super(AppearanceRoute.name, initialChildren: children);

  static const String name = 'AppearanceRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i1.AppearancePage();
    },
  );
}

/// generated route for
/// [_i2.ArgsView]
class ArgsRoute extends _i17.PageRouteInfo<void> {
  const ArgsRoute({List<_i17.PageRouteInfo>? children})
    : super(ArgsRoute.name, initialChildren: children);

  static const String name = 'ArgsRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i2.ArgsView();
    },
  );
}

/// generated route for
/// [_i3.ConnectionSettingsPage]
class ConnectionSettingsRoute extends _i17.PageRouteInfo<void> {
  const ConnectionSettingsRoute({List<_i17.PageRouteInfo>? children})
    : super(ConnectionSettingsRoute.name, initialChildren: children);

  static const String name = 'ConnectionSettingsRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i3.ConnectionSettingsPage();
    },
  );
}

/// generated route for
/// [_i4.GatePage]
class GateRoute extends _i17.PageRouteInfo<GateRouteArgs> {
  GateRoute({
    _i18.Key? key,
    Uri? target,
    _i19.EntryScreen? initialScreen,
    List<_i17.PageRouteInfo>? children,
  }) : super(
         GateRoute.name,
         args: GateRouteArgs(
           key: key,
           target: target,
           initialScreen: initialScreen,
         ),
         initialChildren: children,
       );

  static const String name = 'GateRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<GateRouteArgs>(
        orElse: () => const GateRouteArgs(),
      );
      return _i4.GatePage(
        key: args.key,
        target: args.target,
        initialScreen: args.initialScreen,
      );
    },
  );
}

class GateRouteArgs {
  const GateRouteArgs({this.key, this.target, this.initialScreen});

  final _i18.Key? key;

  final Uri? target;

  final _i19.EntryScreen? initialScreen;

  @override
  String toString() {
    return 'GateRouteArgs{key: $key, target: $target, initialScreen: $initialScreen}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! GateRouteArgs) return false;
    return key == other.key &&
        target == other.target &&
        initialScreen == other.initialScreen;
  }

  @override
  int get hashCode => key.hashCode ^ target.hashCode ^ initialScreen.hashCode;
}

/// generated route for
/// [_i5.HomeView]
class HomeRoute extends _i17.PageRouteInfo<void> {
  const HomeRoute({List<_i17.PageRouteInfo>? children})
    : super(HomeRoute.name, initialChildren: children);

  static const String name = 'HomeRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i5.HomeView();
    },
  );
}

/// generated route for
/// [_i6.LoginPage]
class LoginRoute extends _i17.PageRouteInfo<void> {
  const LoginRoute({List<_i17.PageRouteInfo>? children})
    : super(LoginRoute.name, initialChildren: children);

  static const String name = 'LoginRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i6.LoginPage();
    },
  );
}

/// generated route for
/// [_i7.MenuPage]
class MenuRoute extends _i17.PageRouteInfo<void> {
  const MenuRoute({List<_i17.PageRouteInfo>? children})
    : super(MenuRoute.name, initialChildren: children);

  static const String name = 'MenuRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i7.MenuPage();
    },
  );
}

/// generated route for
/// [_i8.NotificationTestView]
class NotificationTestRoute extends _i17.PageRouteInfo<void> {
  const NotificationTestRoute({List<_i17.PageRouteInfo>? children})
    : super(NotificationTestRoute.name, initialChildren: children);

  static const String name = 'NotificationTestRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i8.NotificationTestView();
    },
  );
}

/// generated route for
/// [_i9.NotificationsView]
class NotificationsRoute extends _i17.PageRouteInfo<void> {
  const NotificationsRoute({List<_i17.PageRouteInfo>? children})
    : super(NotificationsRoute.name, initialChildren: children);

  static const String name = 'NotificationsRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i9.NotificationsView();
    },
  );
}

/// generated route for
/// [_i10.OnboardingPage]
class OnboardingRoute extends _i17.PageRouteInfo<OnboardingRouteArgs> {
  OnboardingRoute({
    _i18.Key? key,
    bool fromConnection = false,
    List<_i17.PageRouteInfo>? children,
  }) : super(
         OnboardingRoute.name,
         args: OnboardingRouteArgs(key: key, fromConnection: fromConnection),
         initialChildren: children,
       );

  static const String name = 'OnboardingRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<OnboardingRouteArgs>(
        orElse: () => const OnboardingRouteArgs(),
      );
      return _i10.OnboardingPage(
        key: args.key,
        fromConnection: args.fromConnection,
      );
    },
  );
}

class OnboardingRouteArgs {
  const OnboardingRouteArgs({this.key, this.fromConnection = false});

  final _i18.Key? key;

  final bool fromConnection;

  @override
  String toString() {
    return 'OnboardingRouteArgs{key: $key, fromConnection: $fromConnection}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! OnboardingRouteArgs) return false;
    return key == other.key && fromConnection == other.fromConnection;
  }

  @override
  int get hashCode => key.hashCode ^ fromConnection.hashCode;
}

/// generated route for
/// [_i11.OverviewView]
class OverviewRoute extends _i17.PageRouteInfo<void> {
  const OverviewRoute({List<_i17.PageRouteInfo>? children})
    : super(OverviewRoute.name, initialChildren: children);

  static const String name = 'OverviewRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i11.OverviewView();
    },
  );
}

/// generated route for
/// [_i12.SettingsView]
class SettingsRoute extends _i17.PageRouteInfo<void> {
  const SettingsRoute({List<_i17.PageRouteInfo>? children})
    : super(SettingsRoute.name, initialChildren: children);

  static const String name = 'SettingsRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i12.SettingsView();
    },
  );
}

/// generated route for
/// [_i13.Skeleton]
class SkeletonRoute extends _i17.PageRouteInfo<void> {
  const SkeletonRoute({List<_i17.PageRouteInfo>? children})
    : super(SkeletonRoute.name, initialChildren: children);

  static const String name = 'SkeletonRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i13.Skeleton();
    },
  );
}

/// generated route for
/// [_i14.StorageErrorPage]
class StorageErrorRoute extends _i17.PageRouteInfo<StorageErrorRouteArgs> {
  StorageErrorRoute({
    _i18.Key? key,
    Uri? target,
    _i19.EntryScreen? initialScreen,
    List<_i17.PageRouteInfo>? children,
  }) : super(
         StorageErrorRoute.name,
         args: StorageErrorRouteArgs(
           key: key,
           target: target,
           initialScreen: initialScreen,
         ),
         initialChildren: children,
       );

  static const String name = 'StorageErrorRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<StorageErrorRouteArgs>(
        orElse: () => const StorageErrorRouteArgs(),
      );
      return _i14.StorageErrorPage(
        key: args.key,
        target: args.target,
        initialScreen: args.initialScreen,
      );
    },
  );
}

class StorageErrorRouteArgs {
  const StorageErrorRouteArgs({this.key, this.target, this.initialScreen});

  final _i18.Key? key;

  final Uri? target;

  final _i19.EntryScreen? initialScreen;

  @override
  String toString() {
    return 'StorageErrorRouteArgs{key: $key, target: $target, initialScreen: $initialScreen}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! StorageErrorRouteArgs) return false;
    return key == other.key &&
        target == other.target &&
        initialScreen == other.initialScreen;
  }

  @override
  int get hashCode => key.hashCode ^ target.hashCode ^ initialScreen.hashCode;
}

/// generated route for
/// [_i7.SubmenuPage]
class SubmenuRoute extends _i17.PageRouteInfo<SubmenuRouteArgs> {
  SubmenuRoute({
    _i18.Key? key,
    required String section,
    List<_i17.PageRouteInfo>? children,
  }) : super(
         SubmenuRoute.name,
         args: SubmenuRouteArgs(key: key, section: section),
         rawPathParams: {'section': section},
         initialChildren: children,
       );

  static const String name = 'SubmenuRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<SubmenuRouteArgs>(
        orElse: () =>
            SubmenuRouteArgs(section: pathParams.getString('section')),
      );
      return _i7.SubmenuPage(key: args.key, section: args.section);
    },
  );
}

class SubmenuRouteArgs {
  const SubmenuRouteArgs({this.key, required this.section});

  final _i18.Key? key;

  final String section;

  @override
  String toString() {
    return 'SubmenuRouteArgs{key: $key, section: $section}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SubmenuRouteArgs) return false;
    return key == other.key && section == other.section;
  }

  @override
  int get hashCode => key.hashCode ^ section.hashCode;
}

/// generated route for
/// [_i15.ToolView]
class ToolRoute extends _i17.PageRouteInfo<void> {
  const ToolRoute({List<_i17.PageRouteInfo>? children})
    : super(ToolRoute.name, initialChildren: children);

  static const String name = 'ToolRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i15.ToolView();
    },
  );
}

/// generated route for
/// [_i16.UpdaterView]
class UpdaterRoute extends _i17.PageRouteInfo<void> {
  const UpdaterRoute({List<_i17.PageRouteInfo>? children})
    : super(UpdaterRoute.name, initialChildren: children);

  static const String name = 'UpdaterRoute';

  static _i17.PageInfo page = _i17.PageInfo(
    name,
    builder: (data) {
      return const _i16.UpdaterView();
    },
  );
}
