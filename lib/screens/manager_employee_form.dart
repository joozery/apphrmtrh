import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';
import 'manager_forms.dart';

const _days = ['อาทิตย์', 'จันทร์', 'อังคาร', 'พุธ', 'พฤหัสบดี', 'ศุกร์', 'เสาร์'];

/// Add (id == null) or edit an employee — web /m/employees/new and /m/employees/[id]/edit.
class ManagerEmployeeForm extends StatefulWidget {
  const ManagerEmployeeForm({super.key, this.id});
  final String? id;
  @override
  State<ManagerEmployeeForm> createState() => _State();
}

class _State extends State<ManagerEmployeeForm> {
  final _c = <String, TextEditingController>{for (final k in ['code', 'password', 'nickname', 'firstName', 'lastName', 'position', 'phone', 'salary', 'positionAllowance', 'diligenceAllowance', 'shiftStart', 'shiftEnd', 'department', 'idCard', 'bankName', 'bankAccount', 'emergencyName', 'emergencyPhone', 'emergencyRelation']) k: TextEditingController()};
  String _prefix = 'นาย', _branch = '';
  int _dayOff = 1;
  DateTime? _start;
  bool _active = true, _seesPay = true, _loading = true, _busy = false;
  List _branches = [];
  String _error = '', _loadError = '';

  bool get _edit => widget.id != null;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final b = (await Api.managerEmployees('', ''))['branches'] as List;
      if (_edit) {
        final d = await Api.managerEmployeeForm(widget.id!);
        _prefix = d['prefix'];
        _branch = d['branchId'];
        _dayOff = d['dayOff'];
        _start = DateTime.tryParse(d['startDate']);
        _active = d['active'] == true;
        _seesPay = d.containsKey('salary');
        for (final k in ['nickname', 'firstName', 'lastName', 'position', 'phone', 'shiftStart', 'shiftEnd', 'department', 'idCard', 'bankName', 'bankAccount', 'emergencyName', 'emergencyPhone', 'emergencyRelation']) {
          _c[k]!.text = '${d[k] ?? ''}';
        }
        if (_seesPay) {
          _c['salary']!.text = '${d['salary']}';
          _c['positionAllowance']!.text = '${d['positionAllowance']}';
          _c['diligenceAllowance']!.text = '${d['diligenceAllowance'] ?? 0}';
        }
      } else {
        _c['salary']!.text = '0';
        _c['positionAllowance']!.text = '0';
        _c['diligenceAllowance']!.text = '0';
      }
      if (mounted) setState(() { _branches = b; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _loadError = e.message; _loading = false; });
    }
  }

  Future<void> _pickTime(String k) async {
    final cur = _c[k]!.text.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: cur.length == 2 ? TimeOfDay(hour: int.tryParse(cur[0]) ?? 8, minute: int.tryParse(cur[1]) ?? 30) : const TimeOfDay(hour: 8, minute: 30),
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!),
    );
    if (t != null) setState(() => _c[k]!.text = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
  }

  bool get _valid =>
      _c['firstName']!.text.trim().isNotEmpty && _c['lastName']!.text.trim().isNotEmpty && _c['position']!.text.trim().isNotEmpty && _branch.isNotEmpty && _start != null &&
      (_edit || (_c['code']!.text.trim().isNotEmpty && _c['password']!.text.length >= 8));

  Future<void> _submit() async {
    setState(() { _busy = true; _error = ''; });
    final body = <String, dynamic>{
      'prefix': _prefix, 'branchId': _branch, 'dayOff': _dayOff, 'startDate': ymd(_start!), 'active': _active,
      for (final k in ['nickname', 'firstName', 'lastName', 'position', 'phone', 'shiftStart', 'shiftEnd', 'salary', 'positionAllowance', 'diligenceAllowance', 'department', 'idCard', 'bankName', 'bankAccount', 'emergencyName', 'emergencyPhone', 'emergencyRelation']) k: _c[k]!.text.trim(),
      if (!_edit) ...{'code': _c['code']!.text.trim(), 'password': _c['password']!.text},
    };
    final r = await confirmAndSend(
      context,
      _edit ? 'บันทึกการแก้ไขข้อมูลของ ${_c['firstName']!.text.trim()}?' : 'เพิ่มพนักงานคนนี้?',
      _edit ? 'การเปลี่ยนเงินเดือนหรือสาขามีผลกับการคำนวณเงินเดือนที่ยังไม่ปิดงวด' : 'ระบบจะสร้างบัญชีเข้าใช้แอปตามรหัสผ่านที่ตั้งไว้ และพนักงานต้องเปลี่ยนรหัสผ่านตอนเข้าครั้งแรก',
      _edit ? 'บันทึก' : 'เพิ่มพนักงาน',
      () => Api.managerSaveEmployee(widget.id, body),
    );
    if (!mounted) return;
    if (r == '') { Navigator.pop(context, true); return; }
    setState(() { _busy = false; _error = r ?? ''; });
  }

  Future<void> _reset() async {
    final pw = TextEditingController();
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('รีเซ็ตรหัสผ่านพนักงาน', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('พนักงานต้องตั้งรหัสผ่านใหม่ตอนเข้าแอปครั้งถัดไป รหัสผ่านเดิมจะใช้ไม่ได้ทันที', style: TextStyle(fontSize: 13, color: mMuted)),
          const SizedBox(height: 10),
          TextField(controller: pw, decoration: const InputDecoration(labelText: 'รหัสผ่านชั่วคราว (8 ตัวขึ้นไป)')),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('รีเซ็ต'))],
      ),
    );
    if (go != true || !mounted) return;
    try {
      await Api.managerResetPassword(widget.id!, pw.text);
      if (mounted) toast(context, 'รีเซ็ตรหัสผ่านแล้ว');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _tf(String k, String hint, {TextInputType? type, int? max, bool refresh = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(controller: _c[k], keyboardType: type, maxLength: max, onChanged: refresh ? (_) => setState(() {}) : null, decoration: InputDecoration(labelText: hint, counterText: '')),
      );

  Widget _time(String k, String label) => Expanded(child: OutlinedButton(onPressed: () => _pickTime(k), child: Text(_c[k]!.text.isEmpty ? label : '$label ${_c[k]!.text}')));

  @override
  Widget build(BuildContext context) => SubPage(
        title: _edit ? 'แก้ไขข้อมูลพนักงาน' : 'เพิ่มพนักงาน',
        trailing: managerPill(),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError.isNotEmpty
                ? Center(child: Text(_loadError))
                : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: mCard(),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        if (!_edit) ...[_tf('code', 'รหัสพนักงาน เช่น EMP007', max: 20, refresh: true), _tf('password', 'รหัสผ่านเริ่มต้น (8 ตัวขึ้นไป)', refresh: true)],
                        Row(children: [
                          Expanded(child: DropdownButtonFormField<String>(initialValue: _prefix, items: [for (final p in ['นาย', 'นาง', 'นางสาว']) DropdownMenuItem(value: p, child: Text(p))], onChanged: (v) => setState(() => _prefix = v ?? 'นาย'))),
                          const SizedBox(width: 8),
                          Expanded(child: TextField(controller: _c['nickname'], maxLength: 30, decoration: const InputDecoration(labelText: 'ชื่อเล่น', counterText: ''))),
                        ]),
                        const SizedBox(height: 10),
                        _tf('firstName', 'ชื่อ', max: 60, refresh: true),
                        _tf('lastName', 'นามสกุล', max: 60, refresh: true),
                        _tf('position', 'ตำแหน่ง', max: 80, refresh: true),
                        DropdownButtonFormField<String>(
                          initialValue: _branch.isEmpty ? null : _branch,
                          hint: const Text('เลือกสาขา'),
                          items: [for (final b in _branches) DropdownMenuItem(value: b['id'] as String, child: Text(b['name'] as String))],
                          onChanged: (v) => setState(() => _branch = v ?? ''),
                        ),
                        const SizedBox(height: 10),
                        dateButton('วันเริ่มงาน', _start, () async { final d = await pickDate(context, _start, first: DateTime(2000)); if (d != null) setState(() => _start = d); }),
                        const SizedBox(height: 10),
                        _tf('phone', 'โทรศัพท์', type: TextInputType.phone, max: 30),
                        DropdownButtonFormField<int>(initialValue: _dayOff, items: [for (final (i, d) in _days.indexed) DropdownMenuItem(value: i, child: Text('วันหยุดประจำสัปดาห์: $d'))], onChanged: (v) => setState(() => _dayOff = v ?? 1)),
                        const SizedBox(height: 10),
                        Row(children: [_time('shiftStart', 'เข้างาน'), const SizedBox(width: 8), _time('shiftEnd', 'ออกงาน')]),
                        const Padding(padding: EdgeInsets.only(top: 4, bottom: 10), child: Text('เว้นว่าง = ตามเวลาของบริษัท', style: TextStyle(fontSize: 12, color: mMuted))),
                        if (_seesPay) Row(children: [
                          Expanded(child: TextField(controller: _c['salary'], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'เงินเดือน'))),
                          const SizedBox(width: 8),
                          Expanded(child: TextField(controller: _c['positionAllowance'], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ค่าตำแหน่ง'))),
                        ]),
                        if (_seesPay) TextField(controller: _c['diligenceAllowance'], keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'เบี้ยขยัน')),
                        _tf('department', 'แผนก', max: 60),
                        _tf('idCard', 'เลขบัตรประชาชน (13 หลัก)', type: TextInputType.number, max: 17),
                        Row(children: [
                          Expanded(child: _tf('bankName', 'ธนาคาร', max: 40)),
                          const SizedBox(width: 8),
                          Expanded(child: _tf('bankAccount', 'เลขบัญชี', type: TextInputType.number, max: 25)),
                        ]),
                        _tf('emergencyName', 'ผู้ติดต่อฉุกเฉิน: ชื่อ', max: 80),
                        Row(children: [
                          Expanded(child: _tf('emergencyPhone', 'โทรศัพท์', type: TextInputType.phone, max: 30)),
                          const SizedBox(width: 8),
                          Expanded(child: _tf('emergencyRelation', 'ความสัมพันธ์', max: 40)),
                        ]),
                        if (_edit) CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, value: _active, onChanged: (v) => setState(() => _active = v ?? true), title: const Text('ยังทำงานอยู่ (เอาออกเมื่อลาออก)', style: TextStyle(fontSize: 14))),
                        errorLine(_error),
                        const SizedBox(height: 10),
                        FilledButton(onPressed: _busy || !_valid ? null : _submit, child: Text(_busy ? 'กำลังบันทึก…' : _edit ? 'บันทึก' : 'เพิ่มพนักงาน')),
                      ]),
                    ),
                    if (_edit) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: mCard(),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          const Text('รีเซ็ตรหัสผ่านพนักงาน', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          const Text('พนักงานต้องตั้งรหัสผ่านใหม่ตอนเข้าแอปครั้งถัดไป', style: TextStyle(fontSize: 12, color: mMuted)),
                          const SizedBox(height: 10),
                          OutlinedButton(onPressed: _reset, child: const Text('รีเซ็ตรหัสผ่าน')),
                        ]),
                      ),
                    ],
                  ]),
      );
}
