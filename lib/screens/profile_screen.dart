import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _p;

  @override
  void initState() {
    super.initState();
    Api.profile().then((m) { if (mounted) setState(() => _p = m); }).catchError((_) {});
  }

  Future<void> _logout() async {
    await Api.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  String _date(String ymd) => thaiDate(ymd).replaceFirst(RegExp(r'^[^ ]+ที่ '), '');

  Widget _card(String title, IconData icon, List<(String, String)> rows) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: lineColor)),
        child: Column(children: [
          Row(children: [
            Container(width: 34, height: 34, decoration: BoxDecoration(color: const Color(0xFFFFF3B0), borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 18)),
            const SizedBox(width: 9),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 8),
          for (var i = 0; i < rows.length; i++) Container(
            decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: Color(0xFFEFEFEB)))),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 2, child: Text(rows[i].$1, style: const TextStyle(fontSize: 14, color: mutedText))),
              Expanded(flex: 3, child: Text(rows[i].$2.isEmpty ? '—' : rows[i].$2, textAlign: TextAlign.end, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1F1F1F)))),
            ]),
          ),
        ]),
      );

  Widget _menu(IconData icon, String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Row(children: [
          Icon(icon, size: 18, color: mutedText), const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
        ])),
      );

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) return const Center(child: CircularProgressIndicator(color: brandInk));
    final nick = '${p['nickname']}';
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
      const Align(alignment: Alignment.centerLeft, child: PageTitle('ข้อมูลของฉัน', flush: true)),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const RadialGradient(center: Alignment.topRight, radius: 1.1, colors: [Color(0xFF2E2A0B), Color(0xFF161616)], stops: [0, 0.68]),
          boxShadow: const [BoxShadow(color: Color(0x20000000), blurRadius: 16, offset: Offset(0, 5))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 76, height: 76, clipBehavior: Clip.antiAlias, alignment: Alignment.center,
              decoration: BoxDecoration(color: const Color(0x24FFFFFF), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0x55FFFFFF))),
              child: p['hasPhoto'] == true
                  ? Image.network(Api.avatarUrl, headers: Api.authHeaders, fit: BoxFit.cover, width: 76, height: 76, errorBuilder: (_, _, _) => Text(_initial(nick), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)))
                  : Text(_initial(nick), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p['fullName']}', style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700, height: 1.3)),
              Text('${p['position']}', style: const TextStyle(color: Color(0xFFF2F2F2), fontSize: 14)),
            ])),
          ]),
          const SizedBox(height: 15),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0x30FFFFFF)))),
            child: Wrap(spacing: 18, runSpacing: 8, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [const Icon(LucideIcons.briefcaseBusiness, size: 15, color: Color(0xFFF2F2F2)), const SizedBox(width: 6), Text('${p['code']}', style: const TextStyle(color: Color(0xFFF2F2F2), fontSize: 13))]),
              Row(mainAxisSize: MainAxisSize.min, children: [const Icon(LucideIcons.mapPin, size: 15, color: Color(0xFFF2F2F2)), const SizedBox(width: 6), Text('${p['branch']}', style: const TextStyle(color: Color(0xFFF2F2F2), fontSize: 13))]),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      _card('ข้อมูลการทำงาน', LucideIcons.briefcaseBusiness, [('วันเริ่มงาน', _date('${p['startDate']}')), ('อายุงาน', '${p['tenure']}')]),
      const SizedBox(height: 14),
      _card('ข้อมูลส่วนตัว', LucideIcons.contactRound, [('ชื่อเล่น', nick), ('เบอร์โทร', '${p['phone']}'), ('เลขบัตรประชาชน', '${p['idCard']}')]),
      const SizedBox(height: 14),
      _card('เงินเดือนและบัญชี', LucideIcons.wallet, [('เงินเดือน', '${baht(p['salary'] as num).substring(1)} บาท'), ('ค่าตำแหน่ง', '${baht(p['positionAllowance'] as num).substring(1)} บาท'), ('เบี้ยขยัน', '${baht((p['diligenceAllowance'] ?? 0) as num).substring(1)} บาท'), ('บัญชีรับเงินเดือน', '${p['bank']}')]),
      const SizedBox(height: 14),
      const Padding(padding: EdgeInsets.symmetric(horizontal: 3), child: Row(children: [Icon(LucideIcons.circleQuestionMark, size: 17, color: mutedText), SizedBox(width: 6), Expanded(child: Text('หากข้อมูลไม่ถูกต้อง ติดต่อฝ่ายบุคคลเพื่อแก้ไข', style: TextStyle(fontSize: 13, color: mutedText)))])),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: lineColor)),
        child: Column(children: [
          _menu(LucideIcons.keyRound, 'เปลี่ยนรหัสผ่าน', () => openSheet(context, const _PasswordForm())),
          const Divider(height: 1, color: Color(0xFFEFEFEB)),
          _menu(LucideIcons.logOut, 'ออกจากระบบ', _logout),
        ]),
      ),
    ]);
  }
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm({this.onDone});
  final VoidCallback? onDone;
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
      if (widget.onDone != null) { widget.onDone!(); return; }
      Navigator.pop(context);
      toast(context, 'เปลี่ยนรหัสผ่านแล้ว');
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Padding(padding: EdgeInsets.only(bottom: 14), child: Text('เปลี่ยนรหัสผ่าน', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        TextField(controller: _cur, obscureText: true, decoration: const InputDecoration(hintText: 'รหัสผ่านปัจจุบัน')),
        const SizedBox(height: 12),
        TextField(controller: _new, obscureText: true, decoration: const InputDecoration(hintText: 'รหัสผ่านใหม่ (อย่างน้อย 8 ตัวอักษร)')),
        const SizedBox(height: 12),
        TextField(controller: _confirm, obscureText: true, decoration: const InputDecoration(hintText: 'ยืนยันรหัสผ่านใหม่')),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Color(0xFFCD2B31), fontSize: 13))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'กำลังบันทึก…' : 'บันทึก')),
      ]);
}

/// Shown over the app until the employee replaces the temporary password HR gave them.
class ForcePasswordScreen extends StatelessWidget {
  const ForcePasswordScreen({super.key});
  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: surface,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 24),
                const InfoCallout('รหัสผ่านนี้เป็นรหัสชั่วคราว กรุณาตั้งรหัสผ่านใหม่ก่อนใช้งานต่อ'),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: lineColor)),
                  child: _PasswordForm(onDone: () => Navigator.pop(context)),
                ),
              ]),
            ),
          ),
        ),
      );
}

/// First letter for the avatar; Thai leading vowels (เ แ โ ใ ไ) are kept with the consonant that follows.
String _initial(String name) {
  if (name.isEmpty) return '';
  final c = name.characters.toList();
  return 'เแโใไ'.contains(c.first) && c.length > 1 ? '${c[0]}${c[1]}' : c.first;
}
