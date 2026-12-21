import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_backdrop.dart';

class IndependentLayout extends StatelessWidget {
  const IndependentLayout({
    super.key,
    required this.title,
    required this.content,
    required this.action,
  });

  final String title;
  final Widget content;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return WallpaperBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: usesCustomWindowChrome
            ? AppTitleBar(title: 'OASX / $title', transparent: true)
            : null,
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child:
              [
                    Image.asset(
                      'assets/images/Icon-app.png',
                      width: 44,
                      height: 44,
                    ).align(alignment: Alignment.centerLeft),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    content,
                    const SizedBox(height: 24),
                    action,
                  ]
                  .column(crossAxisAlignment: CrossAxisAlignment.stretch)
                  .constrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                  ),
        ).center().safeArea(),
      ),
    );
  }
}
