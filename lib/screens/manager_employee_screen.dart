import 'package:flutter/material.dart';
import 'manager_employee_form.dart';
import 'manager_hr_screen.dart';
import '../core/api.dart';
import '../core/ui.dart';
import '../core/widgets.dart';

const _status = {
  'present': ('ตรงเวลา', Color(0xFFE4F6EC), Color(0xFF218358)),
  'late': ('มาสาย', Color(0xFFFFF3D0), Color(0xFF9A6700)),
  'absent': ('ขาดงาน', Color(0xFFFDE8E8), Color(0xFFCD2B31)),
  'leave': ('ลา', Color(0xFFE6F0FF), Color(0xFF0B5CCB)),
  'off': ('วันหยุด', Color(0xFFEEEEEE), Color(0xFF555555)),
};

/// One employee for HR / executive (web /m/employees/[id]).
class ManagerEmployeeScreen extends StatefulWidget {
  const ManagerEmployeeScreen({super.key, required this.id});
  final String id;
  @override
  State<ManagerEmployeeScreen> createState() => _ManagerEmployeeScreenState();
}

class _ManagerEmployeeScreenState extends State<ManagerEmployeeScreen> {
  Map<String, dynamic>? _d;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final d = await Api.managerEmployee(widget.id);
      if (mounted) setState(() { _d = d; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  static const _card = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(16)), border: Border.fromBorderSide(BorderSide(color: Color(0xFFECECE8))));
  static const _muted = TextStyle(fontSize: 12, color: Color(0xFF6B6B66));

  Widget _tile(String label, int n, String unit, {Color? tone}) => Container(
        padding: const EdgeInsets.all(14), decoration: _card,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: _muted),
          Text('$n', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15, color: tone ?? const Color(0xFF111111))),
          Text(unit, style: const TextStyle(fontSize: 11, color: Color(0xFF8A8A84))),
        ]),
      );

  Widget _kv(List<(String, String)> rows) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(children: [
          for (final r in rows) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.$1, style: const TextStyle(fontSize: 14, color: Color(0xFF6B6B66))),
            const SizedBox(width: 14),
            Expanded(child: Text(r.$2, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
          ])),
        ]),
      );

  Widget _box(String title, Widget body) => Container(
        width: double.infinity, margin: const EdgeInsets.only(top: 14), padding: const EdgeInsets.all(14), decoration: _card,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), body]),
      );

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return SubPage(
      title: 'ข้อมูลพนักงาน',
      trailing: managerPill(),
      child: _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Color(0xFFA32B39))))
          : d == null ? const Center(child: CircularProgressIndicator()) : _body(d),
    );
  }

  Widget _body(Map d) {
    final s = d['summary'] as Map, used = d['leaveUsed'] as Map;
    final tasks = (d['tasks'] as List).cast<Map>(), hist = (d['history'] as List).cast<Map>();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () async {
              final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ManagerEmployeeForm(id: widget.id)));
              if (ok == true) _load();
            },
            child: const Text('แก้ไขข้อมูล'),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFF0E6A8)), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF7CC), Colors.white])),
          child: Row(children: [
            StaffAvatar(id: d['id'] as String, ini: d['ini'] as String, photo: d['photo'] == true, size: 64), const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              Text('${d['code']} · ${d['position']}', style: _muted),
              Text('${d['branch']}${d['active'] == true ? '' : ' · ลาออกแล้ว'}', style: _muted),
            ])),
          ]),
        ),
        const SizedBox(height: 14),
        // Rows sized by their content (a fixed aspect ratio overflowed with larger text sizes).
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: _tile('มาทำงานเดือนนี้', s['worked'] as int, 'วัน', tone: const Color(0xFF15803D))),
          const SizedBox(width: 10),
          Expanded(child: _tile('มาสาย', s['late'] as int, '${s['lateMinutes']} นาทีรวม', tone: (s['late'] as int) > 0 ? const Color(0xFFA16207) : null)),
        ])),
        const SizedBox(height: 10),
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: _tile('ลา', s['leave'] as int, 'วัน')),
          const SizedBox(width: 10),
          Expanded(child: _tile('ขาดงาน', s['absent'] as int, 'วัน', tone: (s['absent'] as int) > 0 ? const Color(0xFFB42318) : null)),
        ])),
        _box('ข้อมูลทั่วไป', _kv([
          ('เริ่มงาน', thaiDate(d['startDate'] as String)),
          ('อายุงาน', d['tenure'] as String),
          ('โทรศัพท์', (d['phone'] as String).isEmpty ? '—' : d['phone'] as String),
          ('เวลาทำงาน', '${d['shiftStart']} – ${d['shiftEnd']}'),
          if ((d['idCard'] as String? ?? '').isNotEmpty) ('เลขบัตรประชาชน', d['idCard'] as String),
          if ((d['bankAccount'] as String? ?? '').isNotEmpty) ('บัญชีธนาคาร', '${d['bankName']} ${d['bankAccount']}'),
          if (d.containsKey('salary')) ('เงินเดือน', baht(d['salary'] as num)),
          if (d.containsKey('salary')) ('ค่าตำแหน่ง', baht(d['positionAllowance'] as num)),
          if (d.containsKey('salary')) ('เบี้ยขยัน', baht((d['diligenceAllowance'] ?? 0) as num)),
        ])),
        if (d['emergency'] != null) _box('ผู้ติดต่อฉุกเฉิน', _kv([
          ('ชื่อ', (d['emergency'] as Map)['name'] as String),
          ('โทรศัพท์', (d['emergency'] as Map)['phone'] as String),
          ('ความสัมพันธ์', (d['emergency'] as Map)['relation'] as String),
        ])),
        _box('งานของ HR', Column(children: [
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerRecordsScreen(id: widget.id))), icon: const Icon(Icons.history, size: 18), label: const Text('ประวัติ/ประเมิน')),
            OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerEmployeeDocsScreen(id: widget.id))), icon: const Icon(Icons.folder_outlined, size: 18), label: const Text('เอกสาร')),
            OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerAiScreen(id: widget.id))), icon: const Icon(Icons.auto_awesome, size: 18), label: const Text('AI วิเคราะห์')),
            OutlinedButton.icon(onPressed: () async { await changeEmployeePhoto(context, widget.id); _load(); }, icon: const Icon(Icons.photo_camera_outlined, size: 18), label: const Text('เปลี่ยนรูป')),
            if ((d['me'] as Map?)?['role'] == 'executive' && d['active'] != true) OutlinedButton.icon(
              onPressed: () async { if (await anonymizeEmployeeFlow(context, widget.id, d['code'] as String) && mounted) Navigator.pop(context); },
              icon: const Icon(Icons.delete_forever_outlined, size: 18, color: Color(0xFFB42318)), label: const Text('ลบข้อมูล PDPA', style: TextStyle(color: Color(0xFFB42318))),
            ),
          ]),
          if (d['pdpaConsent'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('ยินยอม PDPA แล้ว ${thaiDate((d['pdpaConsent'] as String).substring(0, 10))}', style: _muted)),
        ])),
        _box('วันลาที่ใช้ไปปีนี้', _kv([('ลาป่วย', '${used['sick']} วัน'), ('ลากิจ', '${used['personal']} วัน'), ('ลาอื่นๆ', '${used['other']} วัน')])),
        if (tasks.isNotEmpty) _box('งานที่ค้าง', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final t in tasks) Padding(padding: const EdgeInsets.only(top: 6), child: Text('• ${t['title']} (กำหนด ${thaiDate(t['dueDate'] as String)})', style: _muted)),
        ])),
        const Padding(padding: EdgeInsets.only(top: 20, bottom: 8), child: Text('ประวัติเดือนนี้', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
        if (hist.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('ยังไม่มีประวัติ', style: TextStyle(color: Color(0xFF8A8A84)))))
        else for (final h in hist) Container(
          margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFECECE8))),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(thaiShort(h['date'] as String), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              Text('${h['checkIn'] != null ? '${h['checkIn']} – ${h['checkOut'] ?? 'ยังไม่ออกงาน'}' : '—'}${(h['lateMinutes'] as int) > 0 ? ' · สาย ${h['lateMinutes']} น.' : ''}', style: _muted),
            ])),
            softBadge(_status[h['status']]!.$1, _status[h['status']]!.$2, _status[h['status']]!.$3),
          ]),
        ),
      ]),
    );
  }
}
