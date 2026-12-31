import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

@RoutePage(name: 'RouteTreeRoute')
class RouteTreeView extends StatelessWidget {
  const RouteTreeView({super.key});

  static const path = 'routetreeview';
  static const label = 'menuRouteTree';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      menuId: 'home',
      id: 'route_tree',
      label: label,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final router = AutoRouter.of(context, watch: true);
    final root = router.root;
    final tree = StringBuffer('AppRouter');
    _writeRoutes(tree, root.routeCollection, '/', '');

    final textTheme = Theme.of(context).textTheme;
    final routeStyle = textTheme.bodyMedium?.copyWith(fontFamily: 'monospace');
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(label.tr(), style: textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text('routeTreeDescription'.tr()),
        const SizedBox(height: 16),
        SelectableText(tree.toString(), style: routeStyle),
        const SizedBox(height: 32),
        Text('routeTreeStackTitle'.tr(), style: textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text('routeTreeStackDescription'.tr()),
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: root,
          builder: (context, _) {
            final stack = StringBuffer();
            _writeStack(stack, 'routeTreeRootStack'.tr(), root);
            stack.write('\n\n');
            _writeStack(stack, 'routeTreeMainAreaStack'.tr(), router);
            return SelectableText(stack.toString(), style: routeStyle);
          },
        ),
      ],
    );
  }
}

void _writeRoutes(
  StringBuffer tree,
  RouteCollection collection,
  String parentPath,
  String prefix,
) {
  final routes = collection.routes.toList();
  for (var i = 0; i < routes.length; i++) {
    final route = routes[i];
    final last = i == routes.length - 1;
    final branch = last ? '└─' : '├─';
    final path = _fullPath(parentPath, route.path);
    tree.write('\n$prefix$branch $path  ${route.name}');
    if (route.hasSubTree) {
      final indent = last ? '   ' : '│  ';
      _writeRoutes(
        tree,
        collection.subCollectionOf(route.name),
        path,
        '$prefix$indent',
      );
    }
  }
}

void _writeStack(StringBuffer text, String title, StackRouter router) {
  final routes = router.stackData;
  text.write('$title (${routes.length})');
  for (final route in routes) {
    final path = route.breadcrumbs
        .map((match) => match.stringMatch)
        .fold('/', _fullPath);
    text.write('\n$path  ${route.name}');
  }
}

String _fullPath(String parent, String path) {
  path = path.replaceAll(r'\', '/');
  if (path.startsWith('/')) return path;
  if (path.isEmpty) return parent;
  return parent.endsWith('/') ? '$parent$path' : '$parent/$path';
}
