import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'core/app_theme.dart';
import 'page/splash_screen.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void configureLocalTimeZone() {
  tz.initializeTimeZones();
  final offset = DateTime.now().timeZoneOffset;

  const Map<int, String> indoZones = {
    7: 'Asia/Jakarta',
    8: 'Asia/Makassar',
    9: 'Asia/Jayapura',
  };

  if (offset.inMinutes % 60 == 0 && indoZones.containsKey(offset.inHours)) {
    tz.setLocalLocation(tz.getLocation(indoZones[offset.inHours]!));
    return;
  }

  for (final location in tz.timeZoneDatabase.locations.values) {
    if (location.currentTimeZone.offset == offset.inMilliseconds) {
      tz.setLocalLocation(location);
      return;
    }
  }

  tz.setLocalLocation(tz.UTC);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  configureLocalTimeZone();
  await ThemeController.instance.load();

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('ic_stat_qiraah');

  const InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);

  await flutterLocalNotificationsPlugin.initialize(
    initializationSettings,
    onDidReceiveNotificationResponse: (details) async {},
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'Qiraah',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}
