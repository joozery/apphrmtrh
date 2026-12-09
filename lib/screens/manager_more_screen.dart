import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api.dart';
import 'login_screen.dart';
import 'manager_announcements_screen.dart';
import 'manager_behalf_screen.dart';
import 'manager_holidays_screen.dart';
import 'manager_audit_screen.dart';
import 'manager_documents_screen.dart';
import 'manager_payroll_screen.dart';
import 'manager_reports_screen.dart';
import 'manager_settings_screen.dart';
import 'manager_branches_screen.dart';
import 'manager_tasks_screen.dart';
import 'manager_users_screen.dart';

class ManagerMoreScreen extends StatefulWidget {
  const ManagerMoreScreen({super.key});
  @override
  State<ManagerMoreScreen> createState() => _MoreState();
}

class _MoreState extends State<ManagerMoreScreen> {
  @override
  void initState() {
    super.initState();
    const dev = String.fromEnvironment('DEV_MORE');
    if (dev.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => dev == 'hol' ? const ManagerHolidaysScreen() : dev == 'rep' ? const ManagerReportsScreen() : dev == 'doc' ? const ManagerDocumentsScreen() : dev == 'audit' ? const ManagerAuditScreen() : dev == 'br' ? const ManagerBranchesScreen() : dev == 'usr' ? const ManagerUsersScreen() : dev == 'pay' ? const ManagerPayrollScreen() : dev == 'set' ? const ManagerSettingsScreen() : dev == 'task' ? const ManagerTasksScreen() : dev == 'newtask' ? const NewTaskScreen() : dev == 'behalf' ? const ManagerBehalfScreen() : const ManagerAnnouncementsScreen()));
      });
    }
  }

  Future<void> _logout(BuildContext context) async {
    await Api.logout();
    if (context.mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  Widget _menu(BuildContext context, List<(IconData, String, Widget)> items) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECECE8))),
        child: Column(children: [
          for (final (i, it) in items.indexed) ...[
            if (i > 0) const Divider(height: 1, color: Color(0xFFECECE8)),
            ListTile(
              leading: Icon(it.$1, size: 20),
              title: Text(it.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
              trailing: const Icon(LucideIcons.chevronRight, size: 18, color: Color(0xFF6B6B66)),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => it.$3)),
            ),
          ],
        ]),
      );

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        const Text('เพิ่มเติม', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(Api.managerLabel, style: const TextStyle(fontSize: 13, color: Color(0xFF6B6B66))),
        const SizedBox(height: 14),
        _menu(context, [
          (LucideIcons.banknote, 'เงินเดือน', const ManagerPayrollScreen()),
          (LucideIcons.clipboardList, 'งานที่มอบหมาย', const ManagerTasksScreen()),
          (LucideIcons.userPen, 'บันทึกแทนพนักงาน', const ManagerBehalfScreen()),
          (LucideIcons.fileSpreadsheet, 'รายงาน Excel', const ManagerReportsScreen()),
          (LucideIcons.fileText, 'เอกสาร/หัวกระดาษ', const ManagerDocumentsScreen()),
          (LucideIcons.megaphone, 'ข่าวสาร', const ManagerAnnouncementsScreen()),
          (LucideIcons.calendarHeart, 'วันหยุดบริษัท', const ManagerHolidaysScreen()),
          (LucideIcons.settings, 'ตั้งค่า (เวลาทำงาน / สิทธิ์วันลา)', const ManagerSettingsScreen()),
          if (Api.managerLabel.startsWith('ผู้บริหาร')) (LucideIcons.scrollText, 'ประวัติการใช้งาน', const ManagerAuditScreen()),
        ]),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECECE8))),
          child: ListTile(
            leading: const Icon(LucideIcons.logOut, size: 20, color: Color(0xFF6B6B66)),
            title: const Text('ออกจากระบบ', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () => _logout(context),
          ),
        ),
        const SizedBox(height: 12),
        const Text('การเชื่อมต่อ AI/Push/เครื่องสแกน ตั้งค่าที่ HR Dashboard', style: TextStyle(fontSize: 12, color: Color(0xFF6B6B66))),
      ]);
}
