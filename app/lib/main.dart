import 'dart:async';

import 'package:flutter/material.dart';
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
  final settings = await AppSettings.load();
  await CustomEmotions.load();
  final store = DiaryStore();
  await store.load();
  await NotificationService.init(onOpenCheckin: () => _openEmotionFlow(store));
  runApp(EmotionApp(settings: settings, store: store));
  if (settings.notificationsOn) {
    unawaited(NotificationService.reschedule(settings));
  }
}

void _openEmotionFlow(DiaryStore store) {
  final context = navigatorKey.currentContext;
  if (context != null) unawaited(startEmotionRecord(context, store));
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
        builder: (context, child) => WebFrame(child: child ?? const SizedBox()),
        home: ShellScreen(store: store, settings: settings),
      ),
    );
  }
}
