import 'package:flutter/material.dart';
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
  await initializeDateFormatting('th');
  if (const bool.fromEnvironment('DEV_LOGOUT')) await Api.logout(); // dev only
  const devMgr = String.fromEnvironment('DEV_MGR_TOKEN'); // dev only
  if (devMgr.isNotEmpty) await Api.devManagerToken(devMgr);
  final signedIn = await Api.loadToken();
  Api.onUnauthorized = () => navigatorKey.currentState
      ?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  runApp(TyreSpaceApp(signedIn: signedIn));
}

class TyreSpaceApp extends StatelessWidget {
  const TyreSpaceApp({super.key, required this.signedIn});
  final bool signedIn;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Tyre Space HR',
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('th'),
        supportedLocales: const [Locale('th')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: !signedIn ? const LoginScreen() : Api.role == 'manager' ? const ManagerShell() : const Shell(),
      );
}
