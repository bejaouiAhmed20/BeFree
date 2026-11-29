import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/actions.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';
import '../widgets/common.dart';
import '../widgets/topbar.dart';
import '../widgets/visuals.dart';

Color rarityColor(String r) {
  switch (r) {
    case 'uncommon':
      return const Color(0xFF16A34A);
    case 'rare':
      return const Color(0xFF2563EB);
    case 'epic':
      return const Color(0xFF9333EA);
    case 'legendary':
      return const Color(0xFFD97706);
    case 'mythic':
      return const Color(0xFFDC2626);
    default:
      return const Color(0xFF6B7280);
  }
}

class _ItemCard extends ConsumerWidget {
  const _ItemCard({required this.item, required this.owned, this.width});
  final Json item;
  final bool owned;
  final double? width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    return SizedBox(
      width: width,
      child: Surface(
        padding: const EdgeInsets.all(8),
        onTap: () => push(context, ItemDetailScreen(itemId: item['id'] as int)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.all(6),
              child: ItemPreview(item: item, height: 60),
            ),
          ),
          const SizedBox(height: 6),
          Text(loc(item, 'name', lang), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
          const SizedBox(height: 2),
          Text(t('rarity_${item['rarity']}'),
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: rarityColor(item['rarity'].toString()))),
          const SizedBox(height: 4),
          owned
              ? Row(children: [Icon(Lu.check, size: 13, color: c.greenDeep), const SizedBox(width: 3), Text(t('owned'), style: TextStyle(color: c.greenDeep, fontWeight: FontWeight.w700, fontSize: 11))])
              : Row(children: [const Icon(Lu.coins, size: 13, color: Color(0xFFB45309)), const SizedBox(width: 3), Text(fmt(item['price'] as num), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11))]),
        ]),
      ),
    );
  }
}

// ============================================================================ store home
class StoreScreen extends ConsumerStatefulWidget {
  const StoreScreen({super.key});
  @override
  ConsumerState<StoreScreen> createState() => _StoreState();
}

class _StoreState extends ConsumerState<StoreScreen> {
  int _cat = 0;

  @override
  Widget build(BuildContext context) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final owned = store.ownedIds();
    final all = store.shopItems();

    List<Json> byCat(int i) {
      switch (i) {
        case 1:
          // Avatars tab → Coming Soon (no items to show)
          return <Json>[];
        case 2:
          return all.where((x) => x['category'] == 'banner').toList();
        case 3:
          return all.where((x) => x['category'] == 'decoration' || x['category'] == 'animation').toList();
        case 4:
          return all.where((x) => x['category'] == 'badge').toList();
        default:
          // "All" tab: exclude avatar category
          return all.where((x) => x['category'] != 'avatar').toList();
      }
    }

    Widget hList(String title, String tag) {
      final items = all.where((x) => x['tag'] == tag && x['category'] != 'avatar').toList();
      if (items.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionHeader(title),
        SizedBox(
          height: 208,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _ItemCard(item: items[i], owned: owned.contains(items[i]['id']), width: 150),
          ),
        ),
      ]);
    }

    final list = byCat(_cat);
    return Column(children: [
      TopBar(title: t('nav_store')),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          Surface(
            filled: true,
            child: Row(children: [
              const IconTile(icon: Lu.coins, color: Color(0xFFB45309), bg: Color(0x26F59E0B), size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('coins_available'), style: TextStyle(color: c.text2, fontSize: 12)),
                  Text(fmt(store.coins), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                ]),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42), padding: const EdgeInsets.symmetric(horizontal: 16)),
                onPressed: () => push(context, const InventoryScreen()),
                child: Text(t('inventory')),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          FilterChips(labels: [t('all'), t('avatars'), t('banners'), t('decorations'), t('badges')], index: _cat, onChanged: (i) => setState(() => _cat = i)),
          // Avatars tab → Coming Soon banner
          if (_cat == 1) ...[
            const SizedBox(height: 24),
            Center(
              child: Column(children: [
                Icon(Lu.clock, size: 56, color: c.text2),
                const SizedBox(height: 14),
                Text('Coming Soon', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.text)),
                const SizedBox(height: 8),
                Text('More avatars are on the way.\nStay tuned!',
                    textAlign: TextAlign.center, style: TextStyle(color: c.text2, fontSize: 14, height: 1.5)),
              ]),
            ),
          ] else ...[
            if (_cat == 0) ...[
              hList(t('featured'), 'featured'),
              hList(t('new_items'), 'new'),
              hList(t('popular'), 'popular'),
              SectionHeader(t('all')),
            ] else
              const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.72,
              children: [for (final x in list) _ItemCard(item: x, owned: owned.contains(x['id']))],
            ),
          ],
          const SizedBox(height: 14),
          Text(t('store_note'), style: TextStyle(color: c.text2, fontSize: 12)),
        ]),
      ),
    ]);
  }
}

// ============================================================================ item details
class ItemDetailScreen extends ConsumerWidget {
  const ItemDetailScreen({super.key, required this.itemId});
  final int itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final item = store.item(itemId);
    if (item == null) return Scaffold(appBar: BFAppBar(title: t('store')), body: EmptyState(icon: Lu.shoppingBag, text: t('err_not_found')));
    final owned = store.ownedIds().contains(itemId);
    final equipped = store.isEquipped(itemId);
    final price = item['price'] as int;
    final canBuy = item['is_available'] == true;
    final rc = rarityColor(item['rarity'].toString());

    Widget action;
    if (owned) {
      action = FilledButton(
        style: equipped ? FilledButton.styleFrom(backgroundColor: c.soft, foregroundColor: c.text) : null,
        onPressed: () => runAction(context, ref, () => equipped ? store.unequipItem(itemId) : store.equipItem(itemId), showReward: false),
        child: Text(equipped ? t('unequip') : t('equip')),
      );
    } else if (!canBuy) {
      action = Surface(filled: true, child: Center(child: Text(t('reward_only'), style: TextStyle(color: c.text2, fontWeight: FontWeight.w700))));
    } else {
      action = FilledButton.icon(
        icon: const Icon(Lu.coins, size: 20),
        label: Text('${t('buy')} · ${fmt(price)}'),
        onPressed: () async {
          final ok = await confirm(context, ref, title: t('confirm_buy'), message: '${loc(item, 'name', lang)} · ${fmt(price)} ${t('coins')}', yes: t('buy'));
          if (!ok || !context.mounted) return;
          final res = await runAction(context, ref, () => store.purchaseItem(itemId), showReward: false);
          if (res != null && context.mounted) {
            await showCelebration(context, icon: Lu.gift, color: c.greenDeep, title: t('item_unlocked'), subtitle: loc(item, 'name', lang), custom: SizedBox(height: 90, child: ItemPreview(item: item, height: 90)));
          }
        },
      );
    }

    return Scaffold(
      appBar: BFAppBar(title: t('item_details')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        Container(
          height: 200,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(24)),
          child: ItemPreview(item: item, height: 160),
        ),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: Text(loc(item, 'name', lang), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
          Pill(label: t('rarity_${item['rarity']}'), color: rc, bg: rc.withOpacity(.12)),
        ]),
        const SizedBox(height: 8),
        Text(t('desc_${item['category']}'), style: TextStyle(color: c.text2, fontSize: 15, height: 1.5)),
        const SizedBox(height: 18),
        Surface(
          child: Row(children: [
            Text(t('price'), style: TextStyle(color: c.text2)),
            const Spacer(),
            if (owned)
              Row(children: [Icon(Lu.check, size: 18, color: c.greenDeep), const SizedBox(width: 6), Text(equipped ? t('equipped') : t('owned'), style: TextStyle(color: c.greenDeep, fontWeight: FontWeight.w800))])
            else
              Row(children: [const Icon(Lu.coins, size: 18, color: Color(0xFFB45309)), const SizedBox(width: 6), Text(canBuy ? fmt(price) : '-', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18))]),
          ]),
        ),
        const SizedBox(height: 18),
        action,
        const SizedBox(height: 14),
        Text(t('store_note'), style: TextStyle(color: c.text2, fontSize: 12)),
      ]),
    );
  }
}

// ============================================================================ inventory / customize
class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key, this.customize = false});
  final bool customize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final prof = store.profile;
    final eq = store.equipped();
    final badges = store.equippedBadges();
    final inv = store.inventory();

    List<Json> of(String cat) => inv.where((x) => x['category'] == cat).toList();

    Widget slot(String title, String cat, {List<Widget> leading = const []}) {
      final items = of(cat);
      if (items.isEmpty && leading.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title.isNotEmpty) SectionHeader(title),
        Wrap(spacing: 10, runSpacing: 10, children: [
          ...leading,
          for (final it in items)
            GestureDetector(
              onTap: () => runAction(context, ref, () => store.isEquipped(it['id'] as int) ? store.unequipItem(it['id'] as int) : store.equipItem(it['id'] as int), showReward: false),
              child: Container(
                width: 92,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: c.soft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: store.isEquipped(it['id'] as int) ? c.green : Colors.transparent, width: 2.5),
                ),
                child: Column(children: [
                  SizedBox(height: 56, child: ItemPreview(item: it, height: 56)),
                  const SizedBox(height: 6),
                  Text(loc(it, 'name', lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
        ]),
      ]);
    }

    final freeAv = <Widget>[
      for (final a in freeAvatars)
        GestureDetector(
          onTap: () async {
            if (eq['avatar'] != null) await store.unequipItem(eq['avatar']!['id'] as int);
            await store.updateProfile(avatar: a);
            refreshAll(ref);
          },
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: c.soft,
              shape: BoxShape.circle,
              border: Border.all(
                  color: eq['avatar'] == null && prof['avatar'] == a ? c.green : Colors.transparent,
                  width: 3),
            ),
            child: ClipOval(
              child: Image.asset(a, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 28)),
            ),
          ),
        ),
    ];

    return Scaffold(
      appBar: BFAppBar(title: customize ? t('customize_profile') : t('inventory')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        Text(t('live_preview'), style: TextStyle(color: c.text2, fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 10),
        ProfileCard(
          name: (prof['username'] ?? '').toString(),
          bio: (prof['bio'] ?? '').toString(),
          emoji: (prof['avatar'] ?? freeAvatars.first).toString(),
          bannerItem: eq['banner'],
          avatarItem: eq['avatar'],
          decoItem: eq['decoration'],
          animItem: eq['animation'],
          badges: badges,
          rank: store.streakLevel(),
          lang: lang,
          forceAnimate: true,
        ),
        const SizedBox(height: 8),
        if (inv.isEmpty && !customize)
          Padding(padding: const EdgeInsets.only(top: 24), child: EmptyState(icon: Lu.shoppingBag, text: t('empty_inventory')))
        else ...[
          slot(t('avatars'), 'avatar', leading: freeAv),
          slot(t('banners'), 'banner'),
          slot(t('frame'), 'decoration'),
          slot(t('effect'), 'animation'),
          if (of('badge').isNotEmpty) SectionHeader(t('displayed_badges')),
          if (of('badge').isNotEmpty) slot('', 'badge'),
        ],
        if (customize && inv.isEmpty) ...[
          const SizedBox(height: 18),
          Surface(filled: true, child: Text(t('empty_inventory'), style: TextStyle(color: c.text2))),
        ],
      ]),
    );
  }
}
