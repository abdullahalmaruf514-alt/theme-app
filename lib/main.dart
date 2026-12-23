import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/chat_screen.dart';
import 'services/signaling_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ChangeNotifierProvider(
    create: (_) => SignalingService(),
    child: App(prefs: prefs),
  ));
}

class App extends StatefulWidget {
  const App({super.key, required this.prefs});
  final SharedPreferences prefs;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late bool _dark = widget.prefs.getBool('dark') ?? false;

  void _toggleTheme() {
    setState(() => _dark = !_dark);
    widget.prefs.setBool('dark', _dark);
  }

  ThemeData _theme(Brightness b) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: b));

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Theme Chat',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
        home: ChatScreen(prefs: widget.prefs, onToggleTheme: _toggleTheme),
      );
}
