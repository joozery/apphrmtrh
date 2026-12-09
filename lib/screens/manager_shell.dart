import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api.dart';
import '../core/widgets.dart';
import 'approvals_screen.dart';
import 'manager_attendance_screen.dart';
import 'manager_employees_screen.dart';
import 'manager_home_screen.dart';
import 'manager_more_screen.dart';

/// HR / executive app (web /m). Tabs are added as the screens are built.
class ManagerShell extends StatefulWidget {
  const ManagerShell({super.key});
  @override
  State<ManagerShell> createState() => _ManagerShellState();
}

class _ManagerShellState extends State<ManagerShell> {
  int _index = const int.fromEnvironment('DEV_TAB');

  @override
  void initState() { super.initState(); managerGoTab.addListener(_go); }
  @override
  void dispose() { managerGoTab.removeListener(_go); super.dispose(); }
  void _go() { final t = managerGoTab.value; if (t != null && mounted) { setState(() => _index = t); managerGoTab.value = null; } }

  static const _tabs = [
    (LucideIcons.layoutDashboard, 'ภาพรวม'),
    (LucideIcons.calendarClock, 'ลงเวลา'),
    (LucideIcons.checkCheck, 'อนุมัติ'),
    (LucideIcons.users, 'พนักงาน'),
    (LucideIcons.menu, 'เพิ่มเติม'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          AppHeader(trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: const Color(0x1AFFFFFF), borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0x2EFFFFFF))),
            child: Text(Api.managerLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          )),
          Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: IndexedStack(index: _index, children: const [ManagerHomeScreen(), ManagerAttendanceScreen(), ApprovalsScreen(), ManagerEmployeesScreen(), ManagerMoreScreen()]))),
        ]),
        bottomNavigationBar: AppNav(tabs: _tabs, index: _index, onTap: (i) => setState(() => _index = i), primary: 2),
      );
}
