import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';
import 'manager_announcements_screen.dart' show confirmDialog;
import 'manager_forms.dart';

String _role(String r) => r == 'executive' ? 'ผู้บริหาร' : 'HR';

/// Dashboard users, executives only (web /m/settings/users). The same account signs in to the app and the Dashboard.
class ManagerUsersScreen extends StatefulWidget {
  const ManagerUsersScreen({super.key});
  @override
  State<ManagerUsersScreen> createState() => _State();
}

class _State extends State<ManagerUsersScreen> {
  Map<String, dynamic>? _d;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await Api.managerUsers();
      if (mounted) setState(() => _d = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _edit([Map? u]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => _UserForm(u: u, me: _d!['me'])));
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'ผู้ใช้ Dashboard',
        trailing: managerPill(),
        child: _error.isNotEmpty
            ? Center(child: Text(_error, style: const TextStyle(color: mMuted)))
            : _d == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                    Row(children: [
                      const Expanded(child: Text('บัญชีเดียวกันใช้เข้าแอปและ Dashboard', style: TextStyle(fontSize: 13, color: mMuted))),
                      FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), onPressed: _edit, child: const Text('+ เพิ่ม')),
                    ]),
                    const SizedBox(height: 12),
                    for (final u in (_d!['rows'] as List).cast<Map>())
                      GestureDetector(
                        onTap: () => _edit(u),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: mCard(),
                          child: Row(children: [
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(u['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${u['id']} · ${_role(u['role'])}${u['id'] == _d!['me'] ? ' (คุณ)' : ''}', style: const TextStyle(fontSize: 12, color: mMuted)),
                            ])),
                            const Icon(Icons.chevron_right, color: mMuted),
                          ]),
                        ),
                      ),
                  ]),
      );
}

class _UserForm extends StatefulWidget {
  const _UserForm({this.u, required this.me});
  final Map? u;
  final String me;
  @override
  State<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends State<_UserForm> {
  late final _username = TextEditingController();
  late final _name = TextEditingController(text: widget.u?['name'] ?? '');
  final _pw = TextEditingController();
  late String _roleV = widget.u?['role'] ?? 'hr';
  bool _busy = false;
  String _error = '';
  bool get _edit => widget.u != null;

  Future<void> _save() async {
    setState(() { _busy = true; _error = ''; });
    final r = await confirmAndSend(
      context,
      _edit ? 'บันทึกการแก้ไขผู้ใช้ "${widget.u!['id']}"?' : 'เพิ่มผู้ใช้ Dashboard?',
      _edit ? 'ถ้าตั้งรหัสผ่านใหม่ ผู้ใช้จะถูกออกจากระบบในทุกอุปกรณ์' : 'ผู้ใช้นี้เข้าสู่ระบบได้ทันทีทั้ง Dashboard และแอป',
      'บันทึก',
      () => Api.managerSaveUser({'id': widget.u?['id'] ?? '', 'username': _username.text.trim(), 'name': _name.text.trim(), 'role': _roleV, 'password': _pw.text}),
    );
    if (!mounted) return;
    if (r == '') { Navigator.pop(context, true); return; }
    setState(() { _busy = false; _error = r ?? ''; });
  }

  Future<void> _delete() async {
    if (!await confirmDialog(context, 'ลบผู้ใช้ "${widget.u!['id']}"?', 'ผู้ใช้นี้จะเข้าสู่ระบบไม่ได้อีก', 'ลบ', danger: true)) return;
    try {
      await Api.managerDeleteUser(widget.u!['id']);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: _edit ? 'แก้ไขผู้ใช้' : 'เพิ่มผู้ใช้',
        trailing: managerPill(),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: mCard(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (!_edit) ...[TextField(controller: _username, autocorrect: false, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ชื่อผู้ใช้ (a-z, 0-9)')), const SizedBox(height: 10)],
              TextField(controller: _name, maxLength: 60, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ชื่อที่แสดง', counterText: '')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(initialValue: _roleV, items: const [DropdownMenuItem(value: 'hr', child: Text('HR')), DropdownMenuItem(value: 'executive', child: Text('ผู้บริหาร'))], onChanged: (v) => setState(() => _roleV = v ?? 'hr')),
              const SizedBox(height: 10),
              TextField(controller: _pw, autocorrect: false, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: _edit ? 'รหัสผ่านใหม่ (เว้นว่างถ้าไม่เปลี่ยน)' : 'รหัสผ่าน (8 ตัวขึ้นไป)')),
              errorLine(_error),
              const SizedBox(height: 12),
              FilledButton(onPressed: _busy || _name.text.trim().isEmpty || (!_edit && (_username.text.trim().length < 3 || _pw.text.length < 8)) ? null : _save, child: Text(_busy ? 'กำลังบันทึก…' : 'บันทึก')),
              if (_edit && widget.u!['id'] != widget.me) ...[const SizedBox(height: 8), TextButton(onPressed: _delete, child: const Text('ลบผู้ใช้', style: TextStyle(color: Color(0xFFCD2B31))))],
            ]),
          ),
        ]),
      );
}
