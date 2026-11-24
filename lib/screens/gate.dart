import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../providers.dart';
import 'onboarding.dart';
import 'shell.dart';

/// Splash -> (first run) onboarding + setup -> app. No account, no network.
class RootGate extends ConsumerStatefulWidget {
  const RootGate({super.key});
  @override
  ConsumerState<RootGate> createState() => _RootGateState();
}

class _RootGateState extends ConsumerState<RootGate> {
  bool _splash = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _splash = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(revProvider);
    if (_splash) return const _Splash();
    return ref.read(storeProvider).onboarded ? const Shell() : const OnboardingScreen();
  }
}

class _Splash extends ConsumerWidget {
  const _Splash();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = BF.of(context);
    final t = ref.watch(trProvider);
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset(
              'assets/logo/BeFree_icon.png',
              width: 96,
              height: 96,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(color: c.greenSoft, shape: BoxShape.circle),
                child: Icon(Lu.leaf, size: 48, color: c.greenDeep),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('BeFree', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(t('tagline'), style: TextStyle(fontSize: 15, color: c.text2)),
          const SizedBox(height: 36),
          SizedBox(width: 120, child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(minHeight: 4, color: c.green, backgroundColor: c.soft))),
        ]),
      ),
    );
  }
}
