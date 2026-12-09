import 'package:flutter/material.dart';
import '../core/api.dart';
import 'notifications_screen.dart';
import 'tasks_screen.dart';
import 'calendar_screen.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/widgets.dart';
import 'attendance_screen.dart';
import 'home_screen.dart';
import 'payslips_screen.dart';
import 'profile_screen.dart';
import 'requests_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = const int.fromEnvironment('DEV_TAB');
  @override
  void initState() {
    super.initState();
    goToTab.addListener(_onGoTab);
    refreshUnread();
    _checkMustChange();
    const page = String.fromEnvironment('DEV_PAGE'); // dev only: open a pushed page on launch
    if (page.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => Navigator.push(context, MaterialPageRoute(builder: (_) => page == 'tasks' ? const TasksScreen() : page == 'notices' ? const NotificationsScreen() : const CalendarScreen())));
    }
  }

  void _onGoTab() {
    final t = goToTab.value;
    if (t != null && mounted) { setState(() => _index = t); goToTab.value = null; }
  }

  Future<void> _checkMustChange() async {
    try {
      final me = await Api.me();
      final emp = (me['employee'] ?? me) as Map;
      if (emp['mustChangePassword'] == true && mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ForcePasswordScreen()));
      }
    } catch (_) {}
  }

  @override
  void dispose() { goToTab.removeListener(_onGoTab); super.dispose(); }

  late final _pages = <Widget>[
    HomeScreen(onGo: (i) => setState(() => _index = i)),
    const RequestsScreen(),
    const AttendanceScreen(),
    const PayslipsScreen(),
    const ProfileScreen(),
  ];

  static const _tabs = [
    (LucideIcons.house, 'หน้าหลัก'),
    (LucideIcons.clipboardList, 'ลา/เบิก'),
    (LucideIcons.calendarClock, 'เวลางาน'),
    (LucideIcons.fileText, 'เอกสาร'),
    (LucideIcons.user, 'ข้อมูลฉัน'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        const AppHeader(),
        Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: IndexedStack(index: _index, children: _pages))),
      ]),
      bottomNavigationBar: AppNav(tabs: _tabs, index: _index, onTap: (i) => setState(() => _index = i), primary: 2),
    );
  }
}
