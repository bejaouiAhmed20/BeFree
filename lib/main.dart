import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'providers.dart';
import 'screens/gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final store = await AppStore.open();
    runApp(ProviderScope(
      overrides: [storeProvider.overrideWithValue(store)],
      child: const BeFreeApp(),
    ));
  } catch (e) {
    runApp(_StartupError(message: '$e'));
  }
}

class BeFreeApp extends ConsumerWidget {
  const BeFreeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'BeFree',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(dark: s.dark, lang: s.lang, colorKey: s.themeColor),
      locale: Locale(s.lang),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const RootGate(),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                'BeFree could not open its data file.\n\n$message\n\nYour data was not deleted. Restart the app, or free some storage space and try again.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
}
