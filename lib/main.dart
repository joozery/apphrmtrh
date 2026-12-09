import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/api.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'screens/manager_shell.dart';
import 'screens/shell.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Api.onUnauthorized = () => navigatorKey.currentState
      ?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  runApp(const TyreSpaceApp());
}

/// Startup work shown behind the splash: locale data + stored session. Kept on screen at least 1.2s so it never flashes.
Future<bool> _boot() async {
  final results = await Future.wait([
    () async { await initializeDateFormatting('th'); return Api.loadToken(); }(),
    Future<void>.delayed(const Duration(milliseconds: 1200)),
  ]);
  return results[0] as bool;
}

class TyreSpaceApp extends StatelessWidget {
  const TyreSpaceApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'THR',
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('th'),
        supportedLocales: const [Locale('th')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.dark, child: child!),
        home: FutureBuilder<bool>(
          future: _boot(),
          builder: (context, snap) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: !snap.hasData
                ? const SplashScreen(key: ValueKey('splash'))
                : KeyedSubtree(
                    key: const ValueKey('app'),
                    child: !snap.data! ? const LoginScreen() : Api.role == 'manager' ? const ManagerShell() : const Shell(),
                  ),
          ),
        ),
      );
}

/// Black launch screen with the app icon artwork and a spinner.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => const AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
        backgroundColor: Color(0xFF0B0B0B),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image(image: AssetImage('assets/img/app-icon.png'), width: 168, height: 168),
            SizedBox(height: 36),
            SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: brandYellow)),
          ]),
        ),
      ));
}
