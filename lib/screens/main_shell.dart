import 'package:flutter/material.dart';

import '../theme.dart';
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
  int _index = 0;

  void _select(int i) {
    setState(() => _index = i);
    _tab.value = i; // tells the tabs which one is showing, so they can refresh
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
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
                    for (final d in _dests)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label),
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
              for (final d in _dests)
                NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: d.label,
                ),
            ],
          ),
        );
      },
    );
  }
}
