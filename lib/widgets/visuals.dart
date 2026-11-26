import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';

/// Profile banner. Store banners use their image or colours (`asset_data.colors`); the default is plain grey.
class BannerView extends StatelessWidget {
  const BannerView({super.key, this.item, this.height = 120, this.radius = 20, this.child});
  final Json? item;
  final double height;
  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    final data = item?['asset_data'];
    final imgPath = item?['preview_url']?.toString() ??
        (data is Map ? (data['image'] ?? data['path'])?.toString() : null);

    if (imgPath != null && imgPath.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          height: height,
          width: double.infinity,
          color: c.soft,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imgPath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: c.soft),
              ),
              if (child != null) child!,
            ],
          ),
        ),
      );
    }

    BoxDecoration deco;
    if (data is Map && data['colors'] is List) {
      var colors = (data['colors'] as List).map((x) => hexColor(x.toString())).toList();
      if (colors.length == 1) colors = [colors.first, colors.first];
      deco = BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      );
    } else {
      deco = BoxDecoration(borderRadius: BorderRadius.circular(radius), color: c.soft);
    }
    return Container(height: height, decoration: deco, child: child);
  }
}

/// Looping effect drawn around an avatar (pulse / sparkle / fire).
class FxOverlay extends StatefulWidget {
  const FxOverlay({super.key, required this.type, required this.color, required this.size});
  final String type;
  final Color color;
  final double size;
  @override
  State<FxOverlay> createState() => _FxOverlayState();
}

class _FxOverlayState extends State<FxOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final v = _c.value;
        switch (widget.type) {
          case 'sparkle':
            return Transform.rotate(
              angle: v * 2 * math.pi,
              child: SizedBox(
                width: s * 1.3,
                height: s * 1.3,
                child: Stack(children: [
                  for (var i = 0; i < 6; i++)
                    Align(
                      alignment: Alignment(math.cos(i * math.pi / 3), math.sin(i * math.pi / 3)),
                      child: Icon(Lu.sparkles, size: s * .14, color: widget.color),
                    ),
                ]),
              ),
            );
          case 'fire':
            final f = 0.5 + 0.5 * math.sin(v * 2 * math.pi * 3);
            return Container(
              width: s * 1.1,
              height: s * 1.1,
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                BoxShadow(color: widget.color.withOpacity(.35 + .35 * f), blurRadius: 14 + 14 * f, spreadRadius: 2 + 3 * f),
              ]),
            );
          default:
            final scale = 1.0 + 0.3 * v;
            return Opacity(
              opacity: 1 - v,
              child: Container(
                width: s * scale,
                height: s * scale,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: widget.color, width: 3)),
              ),
            );
        }
      },
    );
  }
}

/// Avatar with optional store avatar, frame and effect. [emoji] is now an asset path for the free avatar image.
class AvatarView extends ConsumerWidget {
  const AvatarView({
    super.key,
    required this.size,
    this.emoji,
    this.equipped = const {},
    this.avatarItem,
    this.decoItem,
    this.animItem,
    this.forceAnimate = false,
  });
  final double size;
  final String? emoji;
  final Map<String, Json> equipped;
  final Json? avatarItem;
  final Json? decoItem;
  final Json? animItem;
  final bool forceAnimate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = BF.of(context);
    final animate = forceAnimate || ref.watch(settingsProvider).animate;
    final av = avatarItem ?? equipped['avatar'];
    final deco = decoItem ?? equipped['decoration'];
    final fx = animItem ?? equipped['animation'];

    Widget inner;
    if (av != null) {
      final d = (av['asset_data'] as Map?) ?? {};
      final imgPath = av['preview_url']?.toString() ??
          (d['image'] ?? d['path'])?.toString();
      if (imgPath != null && imgPath.isNotEmpty) {
        inner = Image.asset(imgPath, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: c.soft,
                alignment: Alignment.center,
                child: const Icon(Icons.person, size: 32)));
      } else {
        // Legacy store avatar with emoji + bg color
        inner = Container(
          color: hexColor((d['bg'] ?? '#455A64').toString()),
          alignment: Alignment.center,
          child: Text((d['emoji'] ?? '🙂').toString(),
              style: TextStyle(fontSize: size * .45)),
        );
      }
    } else {
      // Free avatar — asset path
      final path = emoji ?? freeAvatars.first;
      if (isAvatarAsset(path)) {
        inner = Image.asset(path, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: c.soft,
                alignment: Alignment.center,
                child: const Icon(Icons.person, size: 32)));
      } else {
        // Legacy emoji fallback (should not appear after migration)
        inner = Container(
          color: c.soft,
          alignment: Alignment.center,
          child: Text(path, style: TextStyle(fontSize: size * .45)),
        );
      }
    }

    var ringColor = c.bg;
    var ringW = 3.0;
    var glow = false;
    if (deco != null) {
      final d = (deco['asset_data'] as Map?) ?? {};
      ringColor = hexColor((d['color'] ?? '#FFFFFF').toString());
      ringW = ((d['width'] ?? 3) as num).toDouble();
      glow = d['glow'] == true;
    }

    final showFx = fx != null && animate;
    final fxData = (fx?['asset_data'] as Map?) ?? {};
    final box = showFx ? size * 1.4 : size;

    return SizedBox(
      width: box,
      height: box,
      child: Stack(alignment: Alignment.center, children: [
        if (showFx)
          FxOverlay(
            type: (fxData['type'] ?? 'pulse').toString(),
            color: hexColor((fxData['color'] ?? '#FFFFFF').toString()),
            size: size,
          ),
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ringColor, width: ringW),
            boxShadow: glow
                ? [BoxShadow(color: ringColor.withValues(alpha: .55), blurRadius: 12, spreadRadius: 1)]
                : null,
          ),
          child: ClipOval(child: inner),
        ),
      ]),
    );
  }
}

/// Small round badge icon.
class BadgeView extends StatelessWidget {
  const BadgeView({super.key, required this.item, this.size = 44});
  final Json item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final d = (item['asset_data'] as Map?) ?? {};
    final color = hexColor((d['color'] ?? '#22C55E').toString());
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(.16), border: Border.all(color: color, width: 2)),
      child: Icon(luIcon(d['icon']?.toString()), size: size * .5, color: color),
    );
  }
}

/// Preview of any cosmetic item according to its category.
class ItemPreview extends StatelessWidget {
  const ItemPreview({super.key, required this.item, this.height = 96});
  final Json item;
  final double height;

  @override
  Widget build(BuildContext context) {
    switch (item['category']) {
      case 'banner':
        return BannerView(item: item, height: height, radius: 16);
      case 'decoration':
        return Center(child: AvatarView(size: height * .62, decoItem: item));
      case 'avatar':
        return Center(child: AvatarView(size: height * .62, avatarItem: item));
      case 'badge':
        return Center(child: BadgeView(item: item, size: height * .6));
      default:
        return Center(child: AvatarView(size: height * .62, animItem: item, forceAnimate: true));
    }
  }
}

/// Compact rank icon + localized rank name badge.
class RankBadge extends StatelessWidget {
  const RankBadge({
    super.key,
    required this.rank,
    required this.lang,
    this.iconSize = 26,
    this.fontSize = 13,
  });
  final Json? rank;
  final String lang;
  final double iconSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final r = rank;
    if (r == null) return const SizedBox.shrink();
    final key = r['name_en']?.toString();
    final label = loc(r, 'name', lang);
    if (label.isEmpty) return const SizedBox.shrink();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Image.asset(
        rankImagePath(key),
        width: iconSize,
        height: iconSize,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: const Color(0xFFD97706)),
      ),
    ]);
  }
}

/// Banner + avatar + name (+ rank badge + badges). Used on the profile and the customize screen.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.name,
    required this.bio,
    required this.emoji,
    required this.bannerItem,
    required this.avatarItem,
    required this.decoItem,
    required this.animItem,
    required this.badges,
    this.rank,
    this.lang = 'en',
    this.forceAnimate = false,
  });
  final String name;
  final String bio;
  final String emoji;
  final Json? bannerItem;
  final Json? avatarItem;
  final Json? decoItem;
  final Json? animItem;
  final List<Json> badges;
  final Json? rank;
  final String lang;
  final bool forceAnimate;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Stack(clipBehavior: Clip.none, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        BannerView(item: bannerItem, height: 120, radius: 22),
        const SizedBox(height: 50),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Name + rank icon on the same row
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(
                child: Text(name,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis),
              ),
              if (rank != null) ...[
                const SizedBox(width: 8),
                RankBadge(rank: rank, lang: lang, iconSize: 36, fontSize: 13),
              ],
            ]),
            if (bio.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(bio, style: TextStyle(color: c.text2, fontSize: 14)),
            ],
            if (badges.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [for (final b in badges) BadgeView(item: b, size: 38)]),
            ],
          ]),
        ),
      ]),
      PositionedDirectional(
        start: 16,
        top: 120 - 44,
        child: Consumer(builder: (context, ref, _) {
          return AvatarView(
              size: 88,
              emoji: emoji,
              avatarItem: avatarItem,
              decoItem: decoItem,
              animItem: animItem,
              forceAnimate: forceAnimate);
        }),
      ),
    ]);
  }
}
