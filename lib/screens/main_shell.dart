import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../push_service.dart';
import '../theme.dart';
import '../unread_controller.dart';
import '../widgets/common.dart';
import 'home_screen.dart';
import 'messages_screen.dart';
import 'my_activity_screen.dart';
import 'profile_screen.dart';

class _Dest {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  const _Dest(this.icon, this.selectedIcon, this.label);
}

/// The main app frame: bottom tab bar on phones, side rail on wide screens.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _dests = [
    _Dest(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _Dest(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Messages'),
    _Dest(Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Activity'),
    _Dest(Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  final ValueNotifier<int> _tab = ValueNotifier(0);
  List<StreamSubscription<RemoteMessage>> _pushSubs = [];
  int _index = 0;

  @override
  void initState() {
    super.initState();
    UnreadController.start();
    PushService.syncIfGranted();
    _pushSubs = PushService.attach(
      onForeground: UnreadController.refresh,
      onOpen: () {
        if (mounted) _select(1); // tapped a notification: go to Messages
      },
    );
  }

  void _select(int i) {
    setState(() => _index = i);
    _tab.value = i; // tells the tabs which one is showing, so they can refresh
    if (i == 1) UnreadController.refresh();
  }

  @override
  void dispose() {
    for (final s in _pushSubs) {
      s.cancel();
    }
    UnreadController.stop();
    _tab.dispose();
    super.dispose();
  }

  Widget _icon(int index, bool selected, int unread) {
    final d = _dests[index];
    final icon = Icon(selected ? d.selectedIcon : d.icon);
    if (index != 1 || unread <= 0) return icon;
    return Badge(label: Text(unread > 9 ? '9+' : '$unread'), child: icon);
  }

  @override
  Widget build(BuildContext context) {
    final pages = IndexedStack(
      index: _index,
      children: [
        const HomeScreen(),
        MessagesScreen(tabIndex: _tab, myIndex: 1),
        MyActivityScreen(tabIndex: _tab, myIndex: 2),
        ProfileScreen(onOpenActivity: () => _select(2)),
      ],
    );

    return ValueListenableBuilder<int>(
      valueListenable: UnreadController.count,
      builder: (context, unread, _) {
        return LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth >= 800) {
              return Scaffold(
                body: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: _select,
                      labelType: NavigationRailLabelType.all,
                      backgroundColor: context.card,
                      leading: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: AppLogo(size: 40, showWord: false),
                      ),
                      destinations: [
                        for (var i = 0; i < _dests.length; i++)
                          NavigationRailDestination(
                            icon: _icon(i, false, unread),
                            selectedIcon: _icon(i, true, unread),
                            label: Text(_dests[i].label),
                          ),
                      ],
                    ),
                    VerticalDivider(width: 1, color: context.line),
                    Expanded(child: pages),
                  ],
                ),
              );
            }
            return Scaffold(
              body: pages,
              bottomNavigationBar: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _select,
                backgroundColor: context.card,
                destinations: [
                  for (var i = 0; i < _dests.length; i++)
                    NavigationDestination(
                      icon: _icon(i, false, unread),
                      selectedIcon: _icon(i, true, unread),
                      label: _dests[i].label,
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
