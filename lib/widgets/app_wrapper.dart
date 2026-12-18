import 'package:flutter/material.dart';

import '../nav/menu.dart';
import '../utils/exit_confirmation.dart';
import '../utils/extensions/context_extensions.dart';

class AppWrapper extends StatelessWidget {
  const AppWrapper({
    super.key,
    required this.title,
    required this.body,
    this.searchBar,
    this.endDrawer,
    this.fab,
    this.extendBodyBehindFab = false,
    this.handleSystemBack = true,
  });

  final String title;
  final Widget body;
  final Widget? searchBar;
  final Widget? endDrawer;
  final Widget? fab;
  final bool extendBodyBehindFab;
  final bool handleSystemBack;

  @override
  Widget build(BuildContext context) {
    final appBarColor = context.colorScheme.inversePrimary;
    final backgroundColor = context.theme.scaffoldBackgroundColor;
    final textScaleFactor = MediaQuery.textScalerOf(context).scale(1);
    final toolbarHeight = kToolbarHeight * textScaleFactor;
    final searchBarHeight = 66 * textScaleFactor;

    final scaffold = Scaffold(
      drawer: const Menu(),
      endDrawer: endDrawer,
      floatingActionButton: fab,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(toolbarHeight),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              key: const ValueKey('appbar-background'),
              color: appBarColor,
            ),
            SafeArea(
              top: false,
              bottom: false,
              child: AppBar(
                toolbarHeight: toolbarHeight,
                centerTitle: true,
                title: Text(
                  title.toUpperCase(),
                  style: context.textTheme.titleLarge,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
                automaticallyImplyActions: false,
                foregroundColor: context.colorScheme.primary,
                backgroundColor: Colors.transparent,
                iconTheme: IconThemeData(color: context.colorScheme.secondary),
                leading: Builder(
                  builder: (context) {
                    return IconButton(
                      icon: Image.asset('lib/assets/img/menu.png', width: 25),
                      onPressed: () {
                        Scaffold.of(context).openDrawer();
                      },
                    );
                  },
                ),
                scrolledUnderElevation: 0,
                surfaceTintColor: Colors.transparent,
                actions: [
                  Builder(
                    builder: (context) {
                      if (endDrawer != null) {
                        return IconButton(
                          icon: Image.asset(
                            'lib/assets/img/index.png',
                            width: 25,
                          ),
                          onPressed: () {
                            Scaffold.of(context).openEndDrawer();
                          },
                        );
                      }
                      return SizedBox.shrink();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (searchBar != null)
                Container(height: searchBarHeight, color: appBarColor),
              Expanded(
                child: ColoredBox(
                  key: const ValueKey('body-background'),
                  color: backgroundColor,
                ),
              ),
            ],
          ),
          SafeArea(
            top: false,
            child: Column(
              children: [
                if (searchBar != null)
                  Container(
                    height: searchBarHeight,
                    color: appBarColor,
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: EdgeInsetsGeometry.fromLTRB(
                              5 * textScaleFactor,
                              0,
                              5 * textScaleFactor,
                              5 * textScaleFactor,
                            ),
                            child: searchBar!,
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      5,
                      12,
                      fab == null || extendBodyBehindFab ? 5 : 96,
                    ),
                    child: body,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (!handleSystemBack) {
      return scaffold;
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          requestAppExit(context);
        }
      },
      child: scaffold,
    );
  }
}
