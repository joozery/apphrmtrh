import 'package:flutter/material.dart';
import 'manager_hr_screen.dart';
import '../core/api.dart';
import '../core/ui.dart';
import 'manager_branches_screen.dart';
import 'manager_forms.dart';
import 'manager_users_screen.dart';

const _quota = [('sick', 'ลาป่วย'), ('personal', 'ลากิจ'), ('other', 'ลาอื่นๆ')];

/// Work time, leave quota and (executive) pay visibility — web /m/settings.
class ManagerSettingsScreen extends StatefulWidget {
  const ManagerSettingsScreen({super.key});
  @override
  State<ManagerSettingsScreen> createState() => _State();
}

class _State extends State<ManagerSettingsScreen> {
  final _start = TextEditingController(), _end = TextEditingController(), _pct = TextEditingController();
  final _lateAlert = TextEditingController(), _absentAlert = TextEditingController(), _stale = TextEditingController(), _penalty = TextEditingController(), _grace = TextEditingController(), _free = TextEditingController();
  final _q = {for (final k in _quota) k.$1: TextEditingController()};
  bool _loading = true, _exec = false, _hrSees = true;
  String _loadError = '', _workErr = '', _quotaErr = '', _permErr = '';
  String? _busy;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await Api.managerSettings();
      _start.text = d['work']['shiftStart'];
      _end.text = d['work']['shiftEnd'];
      _pct.text = '${d['work']['advanceLimitPct']}';
      _lateAlert.text = '${d['work']['lateAlert'] ?? 3}';
      _absentAlert.text = '${d['work']['absentAlert'] ?? 2}';
      _stale.text = '${d['work']['staleDays'] ?? 3}';
      _penalty.text = '${d['work']['latePenalty'] ?? 0}';
      _grace.text = '${d['work']['lateGraceMinutes'] ?? 0}';
      _free.text = '${d['work']['lateFreeCount'] ?? 0}';
      for (final k in _quota) { _q[k.$1]!.text = '${d['leaveQuota'][k.$1]}'; }
      if (mounted) setState(() { _exec = d['role'] == 'executive'; _hrSees = d['hrSeesSalary'] != false; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _loadError = e.message; _loading = false; });
    }
  }

  Future<void> _pickTime(TextEditingController c) async {
    final p = c.text.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.tryParse(p[0]) ?? 8, minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0),
      builder: (cx, w) => MediaQuery(data: MediaQuery.of(cx).copyWith(alwaysUse24HourFormat: true), child: w!),
    );
    if (t != null) setState(() => c.text = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
  }

  Future<void> _save(String section, String title, String desc, Map<String, dynamic> body, void Function(String) setErr) async {
    setState(() => _busy = section);
    final r = await confirmAndSend(context, title, desc, 'บันทึก', () => Api.managerSaveSettings({'section': section, ...body}));
    if (!mounted) return;
    setState(() { _busy = null; setErr(r ?? ''); });
    if (r == '') toast(context, 'บันทึกแล้ว');
  }

  Widget _card(String title, List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: mCard(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 10), ...children]),
      );

  Widget _link(IconData icon, String label, Widget page) => GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: mCard(),
          child: Row(children: [Icon(icon, size: 20), const SizedBox(width: 12), Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))), const Icon(Icons.chevron_right, color: mMuted)]),
        ),
      );

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'ตั้งค่า',
        trailing: managerPill(),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError.isNotEmpty
                ? Center(child: Text(_loadError))
                : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                    _card('เวลาทำงาน', [
                      Row(children: [
                        Expanded(child: OutlinedButton(onPressed: () => _pickTime(_start), child: Text('เข้างาน ${_start.text}'))),
                        const SizedBox(width: 8),
                        Expanded(child: OutlinedButton(onPressed: () => _pickTime(_end), child: Text('ออกงาน ${_end.text}'))),
                      ]),
                      const SizedBox(height: 10),
                      TextField(controller: _pct, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'วงเงินเบิกล่วงหน้า (% ของเงินเดือน)')),
                      const SizedBox(height: 10),
                      TextField(controller: _lateAlert, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'แจ้งเตือนมาสายสะสม (ครั้ง/เดือน, 0 = ปิด)')),
                      const SizedBox(height: 10),
                      TextField(controller: _absentAlert, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'แจ้งเตือนขาดงานสะสม (วัน/เดือน, 0 = ปิด)')),
                      const SizedBox(height: 10),
                      TextField(controller: _stale, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'แจ้งเตือนคำขอค้างเกิน (วัน, 0 = ปิด)')),
                      const SizedBox(height: 10),
                      TextField(controller: _penalty, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ค่าปรับมาสาย (บาท/ครั้ง, 0 = ไม่ปรับ)')),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: TextField(controller: _grace, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ผ่อนผัน (นาที)'))),
                        const SizedBox(width: 8),
                        Expanded(child: TextField(controller: _free, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ไม่ปรับ N ครั้งแรก/เดือน'))),
                      ]),
                      errorLine(_workErr),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: _busy != null ? null : () => _save('work', 'บันทึกการตั้งค่าเวลาทำงาน?', 'มีผลกับพนักงานทุกคนทันที', {'shiftStart': _start.text, 'shiftEnd': _end.text, 'advanceLimitPct': _pct.text.trim(), 'latePenalty': _penalty.text.trim(), 'lateGraceMinutes': _grace.text.trim(), 'lateFreeCount': _free.text.trim(), 'lateAlert': _lateAlert.text.trim(), 'absentAlert': _absentAlert.text.trim(), 'staleDays': _stale.text.trim()}, (e) => _workErr = e),
                        child: Text(_busy == 'work' ? 'กำลังบันทึก…' : 'บันทึก'),
                      ),
                    ]),
                    _card('สิทธิ์วันลาต่อปี (0 = ไม่จำกัด)', [
                      for (final k in _quota) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: _q[k.$1], keyboardType: TextInputType.number, decoration: InputDecoration(labelText: k.$2))),
                      errorLine(_quotaErr),
                      FilledButton(
                        onPressed: _busy != null ? null : () => _save('leaveQuota', 'บันทึกสิทธิ์วันลา?', 'ใช้ตรวจใบลาที่บันทึกหรืออนุมัติต่อจากนี้', {for (final k in _quota) k.$1: _q[k.$1]!.text.trim()}, (e) => _quotaErr = e),
                        child: Text(_busy == 'leaveQuota' ? 'กำลังบันทึก…' : 'บันทึก'),
                      ),
                    ]),
                    _link(Icons.store_outlined, 'สาขาและอัตราค่าคอมมิชชัน', const ManagerBranchesScreen()),
                    if (_exec) _link(Icons.manage_accounts_outlined, 'ผู้ใช้ Dashboard', const ManagerUsersScreen()),
                    if (_exec)
                      _card('สิทธิ์การมองเห็นเงินเดือน', [
                        CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, value: _hrSees, onChanged: (v) => setState(() => _hrSees = v ?? true), title: const Text('ให้ HR เห็นตัวเลขเงินเดือน', style: TextStyle(fontSize: 14))),
                        errorLine(_permErr),
                        FilledButton(
                          onPressed: _busy != null ? null : () => _save('permissions', 'เปลี่ยนสิทธิ์การมองเห็นเงินเดือนของ HR?', 'มีผลทันทีกับผู้ใช้ HR ทุกคน', {'hrSeesSalary': _hrSees}, (e) => _permErr = e),
                          child: Text(_busy == 'permissions' ? 'กำลังบันทึก…' : 'บันทึก'),
                        ),
                      ]),
                    _link(Icons.lock_outline, 'เปลี่ยนรหัสผ่านของฉัน', const ManagerChangePasswordScreen()),
                    if (_exec) _link(Icons.auto_awesome, 'ตั้งค่า AI (API key / โควตา)', const ManagerAiSettingsScreen()),
                    if (_exec) _link(Icons.notifications_active_outlined, 'Push และเครื่องสแกน', const ManagerPushScannerScreen()),
                  ]),
      );
}
