import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/custom_emotions.dart';
import 'screens/shell_screen.dart';
import 'services/db_platform.dart';
import 'services/diary_store.dart';
import 'services/notifications.dart';
import 'services/settings.dart';
import 'theme.dart';
import 'widgets/web_frame.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDbPlatform();
  final store = DiaryStore();
  await store.load();
  final settings = await AppSettings.load(legacyCategories: store.legacyCategories);
  await CustomEmotions.load();
  await NotificationService.init(onOpenCheckin: () => _openEmotionFlow(store, settings));
  runApp(EmotionApp(settings: settings, store: store));
  if (settings.notificationsOn) {
    unawaited(NotificationService.reschedule(settings));
  }
}

void _openEmotionFlow(DiaryStore store, AppSettings settings) {
  final context = navigatorKey.currentContext;
  if (context != null) unawaited(startEmotionRecord(context, store, settings));
}

class EmotionApp extends StatelessWidget {
  const EmotionApp({super.key, required this.settings, required this.store});

  final AppSettings settings;
  final DiaryStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        navigatorKey: navigatorKey,
        title: 'Reflector',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: settings.themeMode,
        locale: const Locale('uk'),
        supportedLocales: const [Locale('uk')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          final bg = dark ? Tokens.dark.bg : Tokens.light.bg;
          final icons = dark ? Brightness.light : Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: icons,
              systemNavigationBarColor: bg,
              systemNavigationBarIconBrightness: icons,
            ),
            child: WebFrame(child: child ?? const SizedBox()),
          );
        },
        home: ShellScreen(store: store, settings: settings),
      ),
    );
  }
}
