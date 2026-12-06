import 'package:auto_route/auto_route.dart';

class MainDestination {
  const MainDestination({
    required this.section,
    required this.label,
    this.title,
  });

  static const metaKey = 'mainDestination';

  final MenuSection section;
  final String label;
  final String? title;

  static MainDestination? ofRoute(RouteData? route) =>
      route?.meta[metaKey] as MainDestination?;

  static Iterable<MainDestination> registeredIn(TabsRouter tabs) =>
      tabs.stackData.map(ofRoute).whereType<MainDestination>();

  static MainDestination fromTabs(TabsRouter tabs) {
    final previous = tabs.previousIndex;
    return ofRoute(tabs.currentChild) ??
        (previous == null ? null : ofRoute(tabs.stackData[previous])) ??
        registeredIn(tabs).first;
  }

  void open(TabsRouter tabs) {
    final index = tabs.stackData.indexWhere((route) => ofRoute(route) == this);
    if (index < 0) {
      throw StateError('No registered tab for $label');
    }
    tabs.setActiveIndex(index);
  }
}

enum MenuSection {
  overview('overview', '总览'),
  home('home', '首页'),
  settings('settings', '设置');

  const MenuSection(this.segment, this.label);

  final String segment;
  final String label;

  Iterable<MainDestination> destinations(TabsRouter tabs) =>
      MainDestination.registeredIn(tabs).where((item) => item.section == this);

  static MenuSection? forSegment(String? segment) =>
      values.where((section) => section.segment == segment).firstOrNull;
}
