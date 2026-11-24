import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/i18n.dart';
import 'core/settings.dart';
import 'core/util.dart';
import 'data/store.dart';

/// The single local data store (overridden in main.dart once the file has been opened).
final storeProvider = Provider<AppStore>((ref) => throw UnimplementedError('storeProvider not overridden'));

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, Settings>((ref) => SettingsNotifier(ref.watch(storeProvider)));

final trProvider = Provider<Tr>((ref) {
  final lang = ref.watch(settingsProvider.select((s) => s.lang));
  return (key) => translate(lang, key);
});

final langProvider = Provider<String>((ref) => ref.watch(settingsProvider.select((s) => s.lang)));

final tabProvider = StateProvider<int>((ref) => 0);

/// Bumped after every change to the data. Screens `ref.watch(revProvider)` and then read the store
/// directly (everything is in memory, so reads are instant).
final revProvider = StateProvider<int>((ref) => 0);

/// Call after any action that changes data.
void refreshAll(WidgetRef ref) => ref.read(revProvider.notifier).state++;
