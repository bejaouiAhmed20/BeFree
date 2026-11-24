import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';
import '../screens/misc.dart';
import 'common.dart';

/// Top row of the main tabs: logo + title, coin balance, search and notifications.
class TopBar extends ConsumerWidget {
  const TopBar({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final unread = store.unreadCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: c.greenSoft, shape: BoxShape.circle),
          child: Icon(Lu.leaf, size: 18, color: c.greenDeep),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
        Pill(icon: Lu.coins, label: fmt(store.coins), color: const Color(0xFFB45309), bg: const Color(0x1FF59E0B), onTap: () => push(context, const CoinHistoryScreen())),
        IconButton(tooltip: ref.read(trProvider)('search'), icon: const Icon(Lu.search, size: 22), onPressed: () => push(context, const SearchScreen())),
        Stack(clipBehavior: Clip.none, children: [
          IconButton(tooltip: ref.read(trProvider)('notification_center'), icon: const Icon(Lu.bell, size: 22), onPressed: () => push(context, const NotificationCenterScreen())),
          if (unread > 0)
            PositionedDirectional(
              top: 10,
              end: 12,
              child: Container(width: 9, height: 9, decoration: BoxDecoration(color: c.red, shape: BoxShape.circle, border: Border.all(color: c.bg, width: 1.5))),
            ),
        ]),
      ]),
    );
  }
}
