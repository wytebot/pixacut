import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/app_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('pixcut_media');
  await loadThemeMode();
  try {
    if (kIsWeb) {
      await Firebase.initializeApp(options: const FirebaseOptions(
        apiKey: 'AIzaSyAq_CdVBY2HAcwCR2P4k7L5GTbwPW4FJY4',
        authDomain: 'pixacut-beb25.firebaseapp.com', projectId: 'pixacut-beb25',
        storageBucket: 'pixacut-beb25.firebasestorage.app', messagingSenderId: '299247244034',
        appId: '1:299247244034:web:47ce02dbb8e60bf9f3281b',
        measurementId: 'G-VZ8SWC9HH9'));
    } else { await Firebase.initializeApp(); }
  } catch (_) { /* Native requires its Firebase app config files; web uses the supplied config. */ }
  runApp(const PixcutApp());
}

class PixcutApp extends StatelessWidget {
  const PixcutApp({super.key});
  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF17191D);
    return ValueListenableBuilder<ThemeMode>(valueListenable: pixcutThemeMode, builder: (context, mode, _) => MaterialApp(
      title: 'PixaCut', debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light), scaffoldBackgroundColor: const Color(0xFFF5F6F8), useMaterial3: true, fontFamily: 'Roboto', appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F6F8), elevation: 0), cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),),
      darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark), scaffoldBackgroundColor: const Color(0xFF101114), useMaterial3: true, appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF101114), elevation: 0), cardTheme: CardThemeData(color: const Color(0xFF1B1B20), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),),
      themeMode: mode, home: const _FirstVisitGate(),
    ));
  }
}
class _FirstVisitGate extends StatefulWidget { const _FirstVisitGate(); @override State<_FirstVisitGate> createState() => _FirstVisitGateState(); }
class _FirstVisitGateState extends State<_FirstVisitGate> {
  bool? _seen;
  @override void initState() { super.initState(); _read(); }
  Future<void> _read() async { final p = await SharedPreferences.getInstance(); if (mounted) setState(() => _seen = p.getBool('pixcut_welcome_seen_v1') ?? false); }
  Future<void> _start() async { final p = await SharedPreferences.getInstance(); await p.setBool('pixcut_welcome_seen_v1', true); if (mounted) setState(() => _seen = true); }
  @override Widget build(BuildContext context) => _seen == null ? const Scaffold(body: Center(child: CircularProgressIndicator())) : _seen! ? const HomeScreen() : WelcomeScreen(onStart: _start);
}
