import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';

const charcoal = Color(0xFF1C1E21);
const lightBg = Color(0xFFEEF1F4);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadStore();
  runApp(const App());
}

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
      home: const HomeScreen(),
    );
  }
}
