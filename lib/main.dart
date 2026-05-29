import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'utils/router.dart';

// Handle background FCM messages
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // System UI
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.surface,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  // Lock to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Notifications
  await NotificationService.init();

  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser != null) {
    final token = await NotificationService.getFcmToken();
    if (token != null) {
      await AuthService().updateFcmToken(token);
    }

    final doc = await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
    final data = doc.data();
    if (data != null && data['hasOnboarded'] == true && data['notificationsEnabled'] == true) {
      final hour = data['reminderHour'] as int? ?? 8;
      final minute = data['reminderMinute'] as int? ?? 0;
      await NotificationService.scheduleDailyReminder(
        title: 'Praylog reminder',
        body: 'Take a moment to pray for your prayer list today.',
        hour: hour,
        minute: minute,
      );
    }
  }

  runApp(const ProviderScope(child: PraylogApp()));
}

class PraylogApp extends ConsumerWidget {
  const PraylogApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Praylog',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
      builder: (context, child) {
        // Enforce font scaling limits so layout never breaks
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaleFactor.clamp(0.85, 1.2),
            ),
          ),
          child: child!,
        );
      },
    );
  }
}
