import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'manager_forms.dart';

const _leave = {'sick': 'ลาป่วย', 'personal': 'ลากิจ', 'other': 'ลาอื่นๆ'};

/// Record a leave or cash advance on behalf of an employee (web: /m/approvals/new).
class ManagerBehalfScreen extends StatefulWidget {
  const ManagerBehalfScreen({super.key});
  @override
  State<ManagerBehalfScreen> createState() => _State();
}

class _State extends State<ManagerBehalfScreen> {
  String _kind = 'leave';
  bool get _advance => _kind == 'advance';
  DateTime _fixDate = DateTime.now();
  final _fixIn = TextEditingController(text: '08:30'), _fixOut = TextEditingController();
  String _slipMonth = ymd(DateTime.now()).substring(0, 7), _cert = 'work';
  String? _emp;
  String _type = 'personal';
  DateTime _start = DateTime.now(), _end = DateTime.now();
  final _reason = TextEditingController(), _amount = TextEditingController();
  bool _approveNow = false, _busy = false;
  String _error = '';

  Widget _chip(String label, String kind) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: () => setState(() { _kind = kind; _error = ''; }),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: _kind == kind ? brandInk : Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: _kind == kind ? brandInk : mLine)),
            child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _kind == kind ? brandYellow : brandInk)),
          ),
        ),
      );

  bool get _valid => _emp != null && (_advance ? (int.tryParse(_amount.text) ?? 0) > 0 : true);

  Future<void> _submit() async {
    setState(() { _busy = true; _error = ''; });
    final body = _kind == 'slip'
        ? {'kind': 'slip', 'employee': _emp, 'month': _slipMonth, 'approveNow': _approveNow}
        : _kind == 'certificate'
            ? {'kind': 'certificate', 'employee': _emp, 'certKind': _cert, 'purpose': _reason.text.trim(), 'approveNow': _approveNow}
            : _kind == 'punch'
                ? {'kind': 'punch', 'employee': _emp, 'fixDate': ymd(_fixDate), 'fixIn': _fixIn.text.trim(), 'fixOut': _fixOut.text.trim(), 'note': _reason.text.trim(), 'approveNow': _approveNow}
                : _advance
        ? {'kind': 'advance', 'employee': _emp, 'amount': _amount.text.trim(), 'note': _reason.text.trim(), 'approveNow': _approveNow}
        : {'kind': 'leave', 'employee': _emp, 'type': _type, 'startDate': ymd(_start), 'endDate': ymd(_end), 'reason': _reason.text.trim(), 'approveNow': _approveNow};
    final r = await confirmAndSend(
      context,
      _kind == 'leave' ? 'บันทึกใบลาแทนพนักงาน?' : 'บันทึกคำขอแทนพนักงาน?',
      _kind != 'leave' ? 'คำขอจะเข้าสู่รายการรออนุมัติ' : 'ระบบจะเช็กสิทธิ์วันลาและวันซ้อนก่อนบันทึก',
      'บันทึก',
      () => Api.managerCreateFor(body),
    );
    if (!mounted) return;
    if (r == '') {
      approvalsTab.value = _kind == 'leave' ? 'leave' : 'requests';
      Navigator.pop(context, true);
      return;
    }
    setState(() { _busy = false; _error = r ?? ''; });
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'บันทึกแทนพนักงาน',
        trailing: managerPill(),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [_chip('ใบลา', 'leave'), _chip('เบิกเงินล่วงหน้า', 'advance'), _chip('สลิปย้อนหลัง', 'slip'), _chip('หนังสือรับรอง', 'certificate'), _chip('แก้เวลาลงเวลา', 'punch')])),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: mCard(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              StaffPicker(onChanged: (v) => setState(() => _emp = v)),
              const SizedBox(height: 10),
              if (_kind == 'slip') ...[
                OutlinedButton(onPressed: () async { final d = await pickDate(context, DateTime.tryParse('$_slipMonth-01'), first: DateTime(2020)); if (d != null) setState(() => _slipMonth = ymd(d).substring(0, 7)); }, child: Text('เดือนของสลิป $_slipMonth')),
              ] else if (_kind == 'certificate') ...[
                DropdownButtonFormField<String>(initialValue: _cert, items: const [DropdownMenuItem(value: 'work', child: Text('หนังสือรับรองการทำงาน')), DropdownMenuItem(value: 'salary', child: Text('หนังสือรับรองเงินเดือน'))], onChanged: (v) => setState(() => _cert = v ?? 'work')),
                const SizedBox(height: 10),
                TextField(controller: _reason, maxLength: 300, decoration: const InputDecoration(hintText: 'วัตถุประสงค์', counterText: '')),
              ] else if (_kind == 'punch') ...[
                dateButton('วันที่ต้องการแก้ไข', _fixDate, () async { final d = await pickDate(context, _fixDate, first: DateTime.now().subtract(const Duration(days: 90))); if (d != null) setState(() => _fixDate = d); }),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextField(controller: _fixIn, decoration: const InputDecoration(labelText: 'เข้างาน (HH:MM)'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: _fixOut, decoration: const InputDecoration(labelText: 'ออกงาน (ถ้ามี)'))),
                ]),
                const SizedBox(height: 10),
                TextField(controller: _reason, maxLength: 300, decoration: const InputDecoration(hintText: 'เหตุผล', counterText: '')),
              ] else if (_advance) ...[
                TextField(controller: _amount, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'จำนวนเงิน (บาท)')),
                const SizedBox(height: 10),
                TextField(controller: _reason, maxLength: 300, decoration: const InputDecoration(hintText: 'หมายเหตุ', counterText: '')),
              ] else ...[
                DropdownButtonFormField<String>(initialValue: _type, items: [for (final e in _leave.entries) DropdownMenuItem(value: e.key, child: Text(e.value))], onChanged: (v) => setState(() => _type = v ?? 'personal')),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: dateButton('ตั้งแต่', _start, () async { final d = await pickDate(context, _start); if (d != null) setState(() { _start = d; if (_end.isBefore(d)) _end = d; }); })),
                  const SizedBox(width: 8),
                  Expanded(child: dateButton('ถึง', _end, () async { final d = await pickDate(context, _end, first: _start); if (d != null) setState(() => _end = d); })),
                ]),
                const SizedBox(height: 10),
                TextField(controller: _reason, maxLength: 300, decoration: const InputDecoration(hintText: 'เหตุผล', counterText: '')),
              ],
              CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, value: _approveNow, onChanged: (v) => setState(() => _approveNow = v ?? false), title: const Text('อนุมัติทันที', style: TextStyle(fontSize: 14))),
              errorLine(_error),
              const SizedBox(height: 6),
              FilledButton(onPressed: _busy || !_valid ? null : _submit, child: Text(_busy ? 'กำลังบันทึก…' : _kind == 'leave' ? 'บันทึกใบลา' : 'บันทึกคำขอ')),
            ]),
          ),
        ]),
      );
}
