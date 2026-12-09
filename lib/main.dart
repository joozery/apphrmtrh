import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/api.dart';
import 'core/theme.dart';
import 'core/widgets.dart';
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

/// Full-screen launch screen: the login team photo edge to edge under a dark veil, THR wordmark and a loading indicator.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: const Color(0xFF111111),
          body: Stack(fit: StackFit.expand, children: [
            Image.asset('assets/img/thr-team.webp', fit: BoxFit.cover, alignment: const Alignment(0, -0.2)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xCC111111), Color(0x99111111), Color(0xE6111111)], stops: [0, 0.5, 1]),
              ),
            ),
            SafeArea(
              child: Column(children: [
                const Spacer(flex: 5),
                const WooBrand(inverse: true, height: 64),
                const SizedBox(height: 10),
                const Text('พื้นที่ทำงานของทีมบน THR', style: TextStyle(color: Color(0xFFE8E8E4), fontSize: 14, fontWeight: FontWeight.w500)),
                const Spacer(flex: 5),
                const SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 3, color: brandYellow)),
                const SizedBox(height: 56),
              ]),
            ),
          ]),
        ),
      );
}
