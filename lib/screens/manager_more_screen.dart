import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api.dart';
import 'login_screen.dart';

class ManagerMoreScreen extends StatelessWidget {
  const ManagerMoreScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await Api.logout();
    if (context.mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        const Text('เพิ่มเติม', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(Api.managerLabel, style: const TextStyle(fontSize: 13, color: Color(0xFF6B6B66))),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECECE8))),
          child: ListTile(
            leading: const Icon(LucideIcons.logOut, size: 20, color: Color(0xFF6B6B66)),
            title: const Text('ออกจากระบบ', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () => _logout(context),
          ),
        ),
        const SizedBox(height: 12),
        const Text('เมนูอื่นของฝั่ง HR (เงินเดือน พนักงาน ลงเวลา รายงาน) ยังใช้ได้ที่เว็บ HR Dashboard', style: TextStyle(fontSize: 12, color: Color(0xFF6B6B66))),
      ]);
}
