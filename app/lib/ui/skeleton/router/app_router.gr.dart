// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:auto_route/auto_route.dart' as _i12;
import 'package:flutter/material.dart' as _i13;
import 'package:oasx/ui/common/navigator/menu_page.dart' as _i6;
import 'package:oasx/ui/config/args_view.dart' as _i2;
import 'package:oasx/ui/connection/disconnected_page.dart' as _i4;
import 'package:oasx/ui/home/home_view.dart' as _i5;
import 'package:oasx/ui/home/tool_view.dart' as _i11;
import 'package:oasx/ui/onboarding/setup_page.dart' as _i9;
import 'package:oasx/ui/overview/overview_view.dart' as _i7;
import 'package:oasx/ui/settings/appearance_page.dart' as _i1;
import 'package:oasx/ui/settings/connection_settings_page.dart' as _i3;
import 'package:oasx/ui/settings/settings_view.dart' as _i8;
import 'package:oasx/ui/skeleton/skeleton.dart' as _i10;

/// generated route for
/// [_i1.AppearancePage]
class AppearanceRoute extends _i12.PageRouteInfo<void> {
  const AppearanceRoute({List<_i12.PageRouteInfo>? children})
    : super(AppearanceRoute.name, initialChildren: children);

  static const String name = 'AppearanceRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i1.AppearancePage();
    },
  );
}

/// generated route for
/// [_i2.ArgsView]
class ArgsRoute extends _i12.PageRouteInfo<void> {
  const ArgsRoute({List<_i12.PageRouteInfo>? children})
    : super(ArgsRoute.name, initialChildren: children);

  static const String name = 'ArgsRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i2.ArgsView();
    },
  );
}

/// generated route for
/// [_i3.ConnectionSettingsPage]
class ConnectionSettingsRoute extends _i12.PageRouteInfo<void> {
  const ConnectionSettingsRoute({List<_i12.PageRouteInfo>? children})
    : super(ConnectionSettingsRoute.name, initialChildren: children);

  static const String name = 'ConnectionSettingsRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i3.ConnectionSettingsPage();
    },
  );
}

/// generated route for
/// [_i4.DisconnectedPage]
class DisconnectedRoute extends _i12.PageRouteInfo<void> {
  const DisconnectedRoute({List<_i12.PageRouteInfo>? children})
    : super(DisconnectedRoute.name, initialChildren: children);

  static const String name = 'DisconnectedRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i4.DisconnectedPage();
    },
  );
}

/// generated route for
/// [_i5.HomeView]
class HomeRoute extends _i12.PageRouteInfo<void> {
  const HomeRoute({List<_i12.PageRouteInfo>? children})
    : super(HomeRoute.name, initialChildren: children);

  static const String name = 'HomeRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i5.HomeView();
    },
  );
}

/// generated route for
/// [_i6.MenuIndexPage]
class MenuIndexRoute extends _i12.PageRouteInfo<void> {
  const MenuIndexRoute({List<_i12.PageRouteInfo>? children})
    : super(MenuIndexRoute.name, initialChildren: children);

  static const String name = 'MenuIndexRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i6.MenuIndexPage();
    },
  );
}

/// generated route for
/// [_i6.MenuPage]
class MenuRoute extends _i12.PageRouteInfo<void> {
  const MenuRoute({List<_i12.PageRouteInfo>? children})
    : super(MenuRoute.name, initialChildren: children);

  static const String name = 'MenuRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i6.MenuPage();
    },
  );
}

/// generated route for
/// [_i7.OverviewView]
class OverviewRoute extends _i12.PageRouteInfo<void> {
  const OverviewRoute({List<_i12.PageRouteInfo>? children})
    : super(OverviewRoute.name, initialChildren: children);

  static const String name = 'OverviewRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i7.OverviewView();
    },
  );
}

/// generated route for
/// [_i8.SettingsView]
class SettingsRoute extends _i12.PageRouteInfo<void> {
  const SettingsRoute({List<_i12.PageRouteInfo>? children})
    : super(SettingsRoute.name, initialChildren: children);

  static const String name = 'SettingsRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i8.SettingsView();
    },
  );
}

/// generated route for
/// [_i9.SetupPage]
class SetupRoute extends _i12.PageRouteInfo<SetupRouteArgs> {
  SetupRoute({
    _i13.Key? key,
    bool fromConnection = false,
    List<_i12.PageRouteInfo>? children,
  }) : super(
         SetupRoute.name,
         args: SetupRouteArgs(key: key, fromConnection: fromConnection),
         initialChildren: children,
       );

  static const String name = 'SetupRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<SetupRouteArgs>(
        orElse: () => const SetupRouteArgs(),
      );
      return _i9.SetupPage(key: args.key, fromConnection: args.fromConnection);
    },
  );
}

class SetupRouteArgs {
  const SetupRouteArgs({this.key, this.fromConnection = false});

  final _i13.Key? key;

  final bool fromConnection;

  @override
  String toString() {
    return 'SetupRouteArgs{key: $key, fromConnection: $fromConnection}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SetupRouteArgs) return false;
    return key == other.key && fromConnection == other.fromConnection;
  }

  @override
  int get hashCode => key.hashCode ^ fromConnection.hashCode;
}

/// generated route for
/// [_i10.Skeleton]
class SkeletonRoute extends _i12.PageRouteInfo<void> {
  const SkeletonRoute({List<_i12.PageRouteInfo>? children})
    : super(SkeletonRoute.name, initialChildren: children);

  static const String name = 'SkeletonRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i10.Skeleton();
    },
  );
}

/// generated route for
/// [_i6.SubmenuPage]
class SubmenuRoute extends _i12.PageRouteInfo<SubmenuRouteArgs> {
  SubmenuRoute({
    _i13.Key? key,
    required String section,
    List<_i12.PageRouteInfo>? children,
  }) : super(
         SubmenuRoute.name,
         args: SubmenuRouteArgs(key: key, section: section),
         rawPathParams: {'section': section},
         initialChildren: children,
       );

  static const String name = 'SubmenuRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<SubmenuRouteArgs>(
        orElse: () =>
            SubmenuRouteArgs(section: pathParams.getString('section')),
      );
      return _i6.SubmenuPage(key: args.key, section: args.section);
    },
  );
}

class SubmenuRouteArgs {
  const SubmenuRouteArgs({this.key, required this.section});

  final _i13.Key? key;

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
/// [_i11.ToolView]
class ToolRoute extends _i12.PageRouteInfo<void> {
  const ToolRoute({List<_i12.PageRouteInfo>? children})
    : super(ToolRoute.name, initialChildren: children);

  static const String name = 'ToolRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i11.ToolView();
    },
  );
}
