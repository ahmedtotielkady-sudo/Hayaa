
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:zego_uikit/zego_uikit.dart';
import 'core/Utils/app_routes.dart';
import 'core/Utils/local_store.dart';
import 'features/splash/views/splash_view.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';


Future<void> main() async{
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await Firebase.initializeApp();
  FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();
  var initializationSettingsAndroid =
  AndroidInitializationSettings('@mipmap/ic_launcher');
  var initializationSettingsIOS = IOSInitializationSettings();
  var initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid, iOS: initializationSettingsIOS);
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  ZegoUIKit().initLog().then((value){
    runApp(
        EasyLocalization(
            supportedLocales: [
              Locale('en','US'),
              Locale('ar','DZ'),
            ],
            path: 'lib/core/Utils/assets/lang',
            child: const MyApp()
        )
    );
  });

}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  _MyApp createState()=>_MyApp();
}

class _MyApp extends State<MyApp>with WidgetsBindingObserver{
  static FirebaseAnalytics analytics = FirebaseAnalytics.instance;
  static FirebaseAnalyticsObserver observer =
  FirebaseAnalyticsObserver(analytics: analytics);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state != AppLifecycleState.paused &&
        state != AppLifecycleState.inactive &&
        state != AppLifecycleState.resumed) {
      return;
    }
    final user = await LocalStore.instance.currentUser();
    final uid = user?['uid']?.toString();
    if (uid == null || uid.isEmpty) return;
    await LocalStore.instance.updateUser(uid, {
      'seen_at': state == AppLifecycleState.resumed
          ? 'online'
          : DateTime.now().toUtc().toIso8601String(),
    });
  }
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
      ),
      routes: appRoutes,
      initialRoute: SplashView.id,

    );
  }
}
