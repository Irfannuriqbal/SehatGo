import 'package:flutter/material.dart';

class StartupPage extends StatefulWidget {
  const StartupPage({super.key, required this.initialize, required this.ready});

  final Future<void> Function() initialize;
  final Widget ready;

  @override
  State<StartupPage> createState() => _StartupPageState();
}

class _StartupPageState extends State<StartupPage> {
  late Future<void> loading = widget.initialize();

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: loading,
    builder: (context, state) {
      if (state.connectionState == ConnectionState.done && !state.hasError) {
        return widget.ready;
      }

      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFFE8F5E9),
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.monitor_heart_outlined,
                      color: Color(0xFF2E7D32),
                      size: 64,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'SehatGo',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B5E20),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text('Langkah kecil, hidup lebih sehat.'),
                    const SizedBox(height: 24),
                    if (state.connectionState != ConnectionState.done)
                      const CircularProgressIndicator(color: Color(0xFF2E7D32))
                    else ...[
                      const Text(
                        'Gagal menyiapkan aplikasi. Periksa koneksi lalu coba lagi.',
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            loading = widget.initialize();
                          });
                        },
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
