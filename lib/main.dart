import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/io_client.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/valuation_provider.dart';
import 'providers/settings_provider.dart';
import 'repositories/valuation_repository.dart';
import 'screens/login_screen.dart';
import 'screens/valuation_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

    // Build an HttpClient with a 45-second OS-level connection timeout.
    // This fires at the TCP socket layer on Android/iOS, unlike Future.timeout()
    // which requires the Dart event loop to stay responsive.
    // 45s gives Supabase enough time to wake from cold start on slow networks (Jio).
    final httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 45);
  final ioClient = IOClient(httpClient);

  await Supabase.initialize(
    url: const String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: 'https://YOUR_PROJECT_ID.supabase.co',
    ),
    anonKey: const String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: 'YOUR_SUPABASE_ANON_KEY',
    ),
    httpClient: ioClient,
    realtimeClientOptions: const RealtimeClientOptions(
      eventsPerSecond: 0, // Disable realtime — prevents random-port WebSocket
    ),
  );

  runApp(const GoldValuationApp());
}

class GoldValuationApp extends StatelessWidget {
  const GoldValuationApp({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = ValuationRepository();

      return MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()..load()),
          ChangeNotifierProvider(create: (_) => ValuationProvider(repo)),
          ChangeNotifierProvider(
            create: (_) => SettingsProvider(repo)..load(),
          ),
        ],
        // _AppRoot is passed as child so it is NEVER recreated when theme changes.
        // Consumer only rebuilds MaterialApp (themeMode), not the subtree.
        child: Consumer<SettingsProvider>(
          child: const _AppRoot(),
          builder: (context, sp, child) => MaterialApp(
            title: 'Gold Valuation',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: sp.themeMode,
            home: child,
          ),
        ),
      );
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  bool _ready = false;
  bool _showSlowHint = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
    // Show slow-connection hint after 8s on slow networks (e.g. Jio)
    Future.delayed(const Duration(seconds: 8), () {
      if (mounted && !_ready) setState(() => _showSlowHint = true);
    });
  }

  void _init() {
    final sp = context.read<SettingsProvider>();
    // Apply whatever data is available now (cache or defaults) — don't wait
    _applySettings(sp);
    // Also listen for background network refresh to update rates
    sp.addListener(_onSettingsChanged);
  }

  void _onSettingsChanged() {
    final sp = context.read<SettingsProvider>();
    if (!sp.isLoading) {
      sp.removeListener(_onSettingsChanged);
      // Silently update rate/karat in case network data differs from cache
      final vp = context.read<ValuationProvider>();
      vp.setGoldRate(sp.activeRate);
      vp.setTaxPercent(sp.shopSettings?.taxPercent ?? 3.0);
      vp.setGoldKarat(sp.shopSettings?.defaultKarat ?? '22k');
    }
  }

  void _applySettings(SettingsProvider sp) {
    if (!mounted) return;
    final vp = context.read<ValuationProvider>();
    vp.setGoldRate(sp.activeRate);
    vp.setTaxPercent(sp.shopSettings?.taxPercent ?? 3.0);
    vp.setGoldKarat(sp.shopSettings?.defaultKarat ?? '22k');
    if (vp.items.isEmpty) vp.addItem();
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    // Safe: removeListener is a no-op if listener was already removed
    try {
      context.read<SettingsProvider>().removeListener(_onSettingsChanged);
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();

    // Not logged in → show login screen
    if (!auth.isLoggedIn) {
      return const LoginScreen();
    }

    if (!_ready) {
      return Scaffold(
        backgroundColor: isDark ? AppTheme.surface : AppTheme.surfaceLight,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.diamond_rounded, color: cs.primary, size: 64),
              const SizedBox(height: 20),
              Text(
                'Gold Valuation',
                style: TextStyle(
                  color: cs.primary,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Professional Jewellery Valuation',
                style: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.5), fontSize: 14),
              ),
                const SizedBox(height: 40),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    color: cs.primary,
                    strokeWidth: 2.5,
                  ),
                ),
                if (_showSlowHint) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Slow network detected...\nPlease wait, connecting to server.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: cs.onSurface.withValues(alpha: 0.55),
                      fontSize: 13,
                    ),
                  ),
                ],
            ],
          ),
        ),
      );
    }
    return const ValuationScreen();
  }
}
