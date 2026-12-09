import 'package:flutter/material.dart';
import '../core/api.dart';
import 'notifications_screen.dart';
import 'tasks_screen.dart';
import 'calendar_screen.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme.dart';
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
    final bottom = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      body: Column(children: [
        const AppHeader(),
        Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: IndexedStack(index: _index, children: _pages))),
      ]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: lineColor))),
        padding: EdgeInsets.only(bottom: bottom),
        child: SizedBox(
          height: 70,
          child: Row(children: [
            for (var i = 0; i < _tabs.length; i++) Expanded(child: _navItem(i)),
          ]),
        ),
      ),
    );
  }

  Widget _navItem(int i) {
    final active = i == _index;
    final primary = i == 2;
    final (icon, label) = _tabs[i];
    return InkWell(
      onTap: () => setState(() => _index = i),
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
        if (primary)
          Positioned(
            top: -27,
            child: Container(
              width: 54, height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? brandInk : brandYellow,
                border: Border.all(color: surface, width: 4),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: Icon(icon, size: 24, color: active ? brandYellow : brandInk),
            ),
          ),
        Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (!primary) Icon(icon, size: 21, color: active ? brandInk : mutedText),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: active || primary ? FontWeight.w700 : FontWeight.w500, color: active || primary ? brandInk : mutedText)),
          const SizedBox(height: 8),
        ]),
      ]),
    );
  }
}
