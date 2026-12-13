import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'data.dart';
import 'screens.dart';

final configured = supabaseUrl.startsWith('https://') && supabaseAnonKey.length > 40;
String initError = '';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (configured) {
    try {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
    } catch (e) {
      initError = '$e';
    }
  }
  runApp(const App());
}

const charcoal = Color(0xFF1C1E21);
const lightBg = Color(0xFFEEF1F4);

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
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
  void didChangePlatformBrightness() => setState(() {});

  @override
  Widget build(BuildContext context) {
    isDark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    Widget start;
    if (!configured || initError.isNotEmpty) {
      start = Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Text(initError.isNotEmpty ? 'Could not start: $initError' : 'Setup needed: open lib/config.dart on GitHub, paste your Supabase URL and anon key, then build again.', textAlign: TextAlign.center),
          ),
        ),
      );
    } else if (sb.auth.currentSession == null) {
      start = const LoginScreen();
    } else {
      start = const HomeScreen();
    }
    return MaterialApp(
      title: 'Family Health Records',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: violet,
        scaffoldBackgroundColor: lightBg,
        textTheme: ThemeData.light().textTheme.apply(bodyColor: charcoal, displayColor: charcoal),
        appBarTheme: const AppBarTheme(backgroundColor: lightBg, foregroundColor: charcoal),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: violet,
        scaffoldBackgroundColor: bg,
        appBarTheme: const AppBarTheme(backgroundColor: bg),
      ),
      home: start,
    );
  }
}
