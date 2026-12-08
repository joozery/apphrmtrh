import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';
import 'login_screen.dart';
import 'payslips_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _me;

  @override
  void initState() {
    super.initState();
    Api.me().then((m) { if (mounted) setState(() => _me = m); }).catchError((_) {});
  }

  Future<void> _logout() async {
    await Api.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final m = _me;
    return Scaffold(
      appBar: AppBar(title: const Text('ฉัน'), centerTitle: true),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (m != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${m['firstName']} ${m['lastName']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text('${m['code']} · ${m['position']}'),
          Text('${m['branch']}', style: const TextStyle(color: Colors.black54)),
        ]))),
        const SizedBox(height: 12),
        Card(child: Column(children: [
          ListTile(leading: const Icon(Icons.receipt_long_outlined), title: const Text('สลิปเงินเดือน'), trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PayslipsScreen()))),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.lock_outline), title: const Text('เปลี่ยนรหัสผ่าน'), trailing: const Icon(Icons.chevron_right),
              onTap: () => showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => const _PasswordForm())),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.logout), title: const Text('ออกจากระบบ'), onTap: _logout),
        ])),
      ]),
    );
  }
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm();
  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _cur = TextEditingController(), _new = TextEditingController(), _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  Future<void> _save() async {
    if (_new.text != _confirm.text) { setState(() => _error = 'ยืนยันรหัสผ่านไม่ตรงกัน'); return; }
    setState(() { _busy = true; _error = null; });
    try {
      await Api.changePassword(_cur.text, _new.text);
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'เปลี่ยนรหัสผ่านแล้ว');
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: _cur, obscureText: true, decoration: const InputDecoration(labelText: 'รหัสผ่านปัจจุบัน')),
          const SizedBox(height: 12),
          TextField(controller: _new, obscureText: true, decoration: const InputDecoration(labelText: 'รหัสผ่านใหม่ (อย่างน้อย 8 ตัว)')),
          const SizedBox(height: 12),
          TextField(controller: _confirm, obscureText: true, decoration: const InputDecoration(labelText: 'ยืนยันรหัสผ่านใหม่')),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 16),
          FilledButton(onPressed: _busy ? null : _save, child: const Text('บันทึก')),
        ]),
      );
}
