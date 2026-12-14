import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'activities_page.dart';
import 'auth_page.dart';
import 'startup_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_KEY');

  if (url.isEmpty || key.isEmpty) {
    runApp(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(child: Text('Isi URL dan key melalui dart-define.')),
        ),
      ),
    );
    return;
  }

  runApp(
    StartupPage(
      initialize: () async {
        await Supabase.initialize(url: url, publishableKey: key);
      },
      ready: const SehatGoApp(),
    ),
  );
}

class SehatGoApp extends StatefulWidget {
  const SehatGoApp({super.key});

  @override
  State<SehatGoApp> createState() => _SehatGoAppState();
}

class _SehatGoAppState extends State<SehatGoApp> {
  final auth = Supabase.instance.client.auth;
  late final events = auth.onAuthStateChange;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SehatGo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2E7D32),
      ),
      home: StreamBuilder<AuthState>(
        stream: events,
        builder: (context, snapshot) {
          final user = auth.currentSession?.user;
          if (user == null) {
            return const AuthPage();
          }
          return ActivitiesPage(key: ValueKey(user.id));
        },
      ),
    );
  }
}
