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

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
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
      theme: ThemeData(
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
