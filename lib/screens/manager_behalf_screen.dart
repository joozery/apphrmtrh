import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'manager_forms.dart';

const _leave = {'annual': 'ลาพักร้อน', 'sick': 'ลาป่วย', 'personal': 'ลากิจ', 'other': 'ลาอื่นๆ'};

/// Record a leave or cash advance on behalf of an employee (web: /m/approvals/new).
class ManagerBehalfScreen extends StatefulWidget {
  const ManagerBehalfScreen({super.key});
  @override
  State<ManagerBehalfScreen> createState() => _State();
}

class _State extends State<ManagerBehalfScreen> {
  bool _advance = false;
  String? _emp;
  String _type = 'personal';
  DateTime _start = DateTime.now(), _end = DateTime.now();
  final _reason = TextEditingController(), _amount = TextEditingController();
  bool _approveNow = false, _busy = false;
  String _error = '';

  Widget _chip(String label, bool on) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: () => setState(() { _advance = label == 'เบิกเงินล่วงหน้า'; _error = ''; }),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: on ? brandInk : Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: on ? brandInk : mLine)),
            child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? brandYellow : brandInk)),
          ),
        ),
      );

  bool get _valid => _emp != null && (_advance ? (int.tryParse(_amount.text) ?? 0) > 0 : true);

  Future<void> _submit() async {
    setState(() { _busy = true; _error = ''; });
    final body = _advance
        ? {'kind': 'advance', 'employee': _emp, 'amount': _amount.text.trim(), 'note': _reason.text.trim(), 'approveNow': _approveNow}
        : {'kind': 'leave', 'employee': _emp, 'type': _type, 'startDate': ymd(_start), 'endDate': ymd(_end), 'reason': _reason.text.trim(), 'approveNow': _approveNow};
    final r = await confirmAndSend(
      context,
      _advance ? 'บันทึกคำขอเบิกเงินแทนพนักงาน?' : 'บันทึกใบลาแทนพนักงาน?',
      _advance ? 'คำขอจะเข้าสู่รายการรออนุมัติ' : 'ระบบจะเช็กสิทธิ์วันลาและวันซ้อนก่อนบันทึก',
      'บันทึก',
      () => Api.managerCreateFor(body),
    );
    if (!mounted) return;
    if (r == '') {
      approvalsTab.value = _advance ? 'requests' : 'leave';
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
          Row(children: [_chip('ใบลา', !_advance), _chip('เบิกเงินล่วงหน้า', _advance)]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: mCard(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              StaffPicker(onChanged: (v) => setState(() => _emp = v)),
              const SizedBox(height: 10),
              if (_advance) ...[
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
              FilledButton(onPressed: _busy || !_valid ? null : _submit, child: Text(_busy ? 'กำลังบันทึก…' : _advance ? 'บันทึกคำขอ' : 'บันทึกใบลา')),
            ]),
          ),
        ]),
      );
}
