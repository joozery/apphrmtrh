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

/// Launch screen: same look as the login page (yellow glow, white card, team photo) with a loading indicator.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(color: surface, gradient: RadialGradient(center: Alignment.topLeft, radius: 1.3, colors: [Color(0xFFFFF1A8), Color(0x00FFF1A8)], stops: [0, 0.62])),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 40, offset: Offset(0, 12))]),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Align(alignment: Alignment.centerLeft, child: WooBrand()),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          height: 175,
                          child: Stack(fit: StackFit.expand, children: [
                            Image.asset('assets/img/thr-team.webp', fit: BoxFit.cover, alignment: const Alignment(0, -0.2)),
                            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xB3000000), Color(0x00000000)]))),
                            const Positioned(left: 14, bottom: 13, child: Text('พื้นที่ทำงานของทีมบน THR', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Center(child: SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 3, color: brandInk))),
                      const SizedBox(height: 14),
                      const Center(child: Text('กำลังโหลด…', style: TextStyle(color: mutedText, fontWeight: FontWeight.w600))),
                      const SizedBox(height: 8),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
