import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';

/// Bordered surface used instead of heavy cards. [filled] gives the light-grey variant.
class Surface extends StatelessWidget {
  const Surface({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.filled = false, this.radius = 22});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool filled;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Material(
      color: filled ? c.soft : c.bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: filled ? BorderSide.none : BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// Daily status marker: green circle + check, red circle + X, or an empty grey circle.
class StatusCircle extends StatelessWidget {
  const StatusCircle({super.key, required this.status, this.size = 36, this.isToday = false, this.label});
  final String? status; // 'success' | 'fail' | null
  final double size;
  final bool isToday;
  final String? label; // day number shown in empty circles

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    Widget inner;
    Color fill;
    Border? border;
    if (status == 'success') {
      fill = const Color(0xFF22C55E);
      inner = Icon(Lu.check, size: size * .55, color: Colors.white);
    } else if (status == 'fail') {
      fill = c.red;
      inner = Icon(Lu.x, size: size * .55, color: Colors.white);
    } else {
      fill = Colors.transparent;
      border = Border.all(color: c.border, width: 1.5);
      inner = label == null ? const SizedBox.shrink() : Text(label!, style: TextStyle(fontSize: size * .34, fontWeight: FontWeight.w600, color: c.text2));
    }
    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: fill, border: border),
      child: inner,
    );
    if (!isToday) return circle;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.text, width: 1.5)),
      child: circle,
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.icon, this.color, this.bg, this.onTap});
  final String label;
  final IconData? icon;
  final Color? color;
  final Color? bg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    final fg = color ?? c.text;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: bg ?? c.soft, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 6)],
          Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: fg, fontSize: 13)),
        ]),
      ),
    );
  }
}

/// XP and coin reward chips.
class RewardChips extends StatelessWidget {
  const RewardChips({super.key, required this.xp, required this.coins});
  final int xp;
  final int coins;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Wrap(spacing: 8, runSpacing: 6, children: [
      if (xp > 0) Pill(icon: Lu.zap, label: '+$xp XP', color: c.greenDeep, bg: c.greenSoft),
      if (coins > 0) Pill(icon: Lu.coins, label: '$coins', color: const Color(0xFFB45309), bg: const Color(0x1FF59E0B)),
    ]);
  }
}

class Bar extends StatelessWidget {
  const Bar({super.key, required this.value, this.color, this.height = 10});
  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(value: v, minHeight: height, color: color ?? c.green, backgroundColor: c.soft),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.trailing, this.onTrailing});
  final String text;
  final String? trailing;
  final VoidCallback? onTrailing;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Row(children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
        if (trailing != null)
          InkWell(
            onTap: onTrailing,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(trailing!, style: TextStyle(color: onTrailing == null ? c.text2 : c.greenDeep, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          ),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 44, color: c.text2),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: TextStyle(color: c.text2, fontSize: 15)),
        ]),
      ),
    );
  }
}

/// App bar for pushed pages: Lucide back arrow, bold title.
class BFAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BFAppBar({super.key, required this.title, this.actions});
  final String title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: Icon(backIcon(context)),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      actions: actions,
    );
  }
}

/// Pill-shaped segmented tabs (Daily / Weekly / Monthly).
class SegTabs extends StatelessWidget {
  const SegTabs({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 11),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: i == index ? c.bg : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                child: Text(labels[i], style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: i == index ? c.text : c.text2)),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Horizontal filter chips (All / Physical / Mental / Soul).
class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final sel = i == index;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sel ? c.greenDeep : c.soft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(labels[i], style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: sel ? Colors.white : c.text)),
            ),
          );
        },
      ),
    );
  }
}

/// A rounded square with an icon (used on list rows).
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.color, this.bg, this.size = 48});
  final IconData icon;
  final Color? color;
  final Color? bg;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg ?? c.soft, borderRadius: BorderRadius.circular(16)),
      child: Icon(icon, size: size * .5, color: color ?? c.text),
    );
  }
}

Future<bool> confirm(BuildContext context, WidgetRef ref,
    {required String title, required String message, String? yes, bool danger = false}) async {
  final t = ref.read(trProvider);
  final c = BF.of(context);
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'), style: TextStyle(color: c.text2))),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(96, 46),
            backgroundColor: danger ? c.red : c.greenDeep,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yes ?? t('confirm')),
        ),
      ],
    ),
  );
  return r ?? false;
}

void snack(BuildContext context, String msg) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(content: Text(msg)));
}

String monthName(Tr t, int month) => t('m$month');
String weekdayLetter(Tr t, int weekday) => t('d$weekday');
