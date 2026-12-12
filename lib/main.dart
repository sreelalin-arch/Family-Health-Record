import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data.dart';
import 'screens.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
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
    if (supabaseUrl.isEmpty) {
      start = const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Text('Supabase is not configured. Add the SUPABASE_URL and SUPABASE_ANON_KEY secrets in GitHub and build again.', textAlign: TextAlign.center),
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
