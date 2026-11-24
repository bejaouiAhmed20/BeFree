import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../providers.dart';
import 'challenges.dart';
import 'events.dart';
import 'home.dart';
import 'profile.dart';
import 'store_screen.dart';

class Shell extends ConsumerWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    final tab = ref.watch(tabProvider);
    final items = <(IconData, String)>[
      (Lu.house, t('nav_home')),
      (Lu.target, t('nav_challenges')),
      (Lu.calendarDays, t('nav_events')),
      (Lu.shoppingBag, t('nav_store')),
      (Lu.userRound, t('nav_profile')),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: tab, children: const [
          HomeScreen(),
          ChallengesScreen(),
          EventsScreen(),
          StoreScreen(),
          ProfileScreen(),
        ]),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.border))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == tab,
                    label: items[i].$2,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => ref.read(tabProvider.notifier).state = i,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(color: i == tab ? c.greenSoft : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(items[i].$1, size: 22, color: i == tab ? c.greenDeep : c.text2),
                          const SizedBox(height: 3),
                          Text(items[i].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: i == tab ? c.greenDeep : c.text2)),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
