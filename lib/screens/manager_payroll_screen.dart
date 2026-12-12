import 'package:flutter/material.dart';
import 'manager_hr_screen.dart';
import '../core/api.dart';
import '../core/ui.dart';
import '../core/theme.dart';
import 'manager_forms.dart';

const _thMonths = ['มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน', 'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'];
String _thMonth(String ym) { final p = ym.split('-'); return '${_thMonths[int.parse(p[1]) - 1]} ${int.parse(p[0]) + 543}'; }
String _shift(String ym, int by) { final p = ym.split('-'); final d = DateTime(int.parse(p[0]), int.parse(p[1]) + by, 1); return '${d.year}-${d.month.toString().padLeft(2, '0')}'; }

/// Payroll for HR / executive (web /m/payroll).
class ManagerPayrollScreen extends StatefulWidget {
  const ManagerPayrollScreen({super.key});
  @override
  State<ManagerPayrollScreen> createState() => _State();
}

class _State extends State<ManagerPayrollScreen> {
  String _month = '';
  Map<String, dynamic>? _d;
  String _error = '', _actionError = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load([String? m]) async {
    try {
      final d = await Api.managerPayroll(m ?? _month);
      if (mounted) setState(() { _d = d; _month = d['month']; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _act(String action, String title, String desc, String label) async {
    final r = await confirmAndSend(context, title, desc, label, () async {
      setState(() { _busy = true; _actionError = ''; });
      await Api.managerPayrollAct({'action': action, 'month': _month});
    });
    if (!mounted) return;
    setState(() { _busy = false; if (r != null && r.isNotEmpty) _actionError = r; });
    if (r == '') _load();
  }

  Widget _tile(String label, num v, {bool good = false}) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: good ? const Color(0xFFE4F6EC) : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: mLine)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 12, color: mMuted)),
            Text(baht(v), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ]),
        ),
      );

  Widget _actions(Map d) {
    final closed = d['closed'] != null, exec = d['role'] == 'executive', approval = d['approval'] as String;
    final btns = <Widget>[];
    FilledButton f(String label, VoidCallback on, {bool soft = false}) => FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 46), backgroundColor: soft ? const Color(0xFFFFF3B0) : null, foregroundColor: soft ? brandInk : null),
          onPressed: _busy ? null : on,
          child: Text(label),
        );
    if (closed) {
      if (exec) btns.add(f('เปิดงวดใหม่', () => _act('reopen', 'เปิดงวดนี้ใหม่?', 'สลิปที่ปิดแล้วจะถูกลบ และคำนวณใหม่จากข้อมูลปัจจุบัน', 'เปิดงวดใหม่'), soft: true));
    } else {
      if (approval != 'approved') {
        btns.add(exec
            ? f('อนุมัติยอดรวม', () => _act('approve', 'อนุมัติยอดเงินเดือนงวดนี้?', 'ยอดสุทธิรวมตามที่เห็นตอนนี้', 'อนุมัติยอดรวม'), soft: true)
            : f(approval == 'none' ? 'ส่งขออนุมัติผู้บริหาร' : 'ส่งขออนุมัติอีกครั้ง', () => _act('request', 'ส่งยอดให้ผู้บริหารอนุมัติ?', 'ถ้าแก้ตัวเลขภายหลัง ต้องขออนุมัติใหม่', 'ส่งขออนุมัติ'), soft: true));
      }
      btns.add(f('ปิดงวด', () => _act('close', 'ปิดงวดเงินเดือนนี้?', 'สลิปจะถูกบันทึกตามตัวเลขปัจจุบันและแก้ไขไม่ได้ (ผู้บริหารเปิดงวดใหม่ได้)', 'ปิดงวด')));
    }
    return Row(children: [for (final (i, b) in btns.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: b)]]);
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return SubPage(
      title: 'เงินเดือน',
      trailing: managerPill(),
      child: _error.isNotEmpty
          ? Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(_error, textAlign: TextAlign.center, style: const TextStyle(color: mMuted))))
          : d == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                    Text(d['closed'] != null ? 'ปิดงวดแล้ว ${(d['closed']['at'] as String).substring(0, 10)} โดย ${d['closed']['by']}' : 'ยังไม่ปิดงวด · ตัวเลขคำนวณสดจากข้อมูลปัจจุบัน', style: const TextStyle(fontSize: 13, color: mMuted)),
                    Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManagerAiScreen())), icon: const Icon(Icons.auto_awesome, size: 16), label: const Text('AI สรุปเงินเดือน'))),
                    Container(
                      decoration: mCard(),
                      child: Row(children: [
                        IconButton(onPressed: () => _load(_shift(_month, -1)), icon: const Icon(Icons.chevron_left)),
                        Expanded(child: Text(_thMonth(_month), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
                        _month.compareTo(d['current']) < 0 ? IconButton(onPressed: () => _load(_shift(_month, 1)), icon: const Icon(Icons.chevron_right)) : const SizedBox(width: 48),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [_tile('รายได้รวม', d['gross']), const SizedBox(width: 8), _tile('จ่ายสุทธิ', d['net'], good: true)]),
                    if (d['noPunchData'] == true && d['closed'] == null) const Padding(padding: EdgeInsets.only(top: 8), child: Text('เดือนนี้ยังไม่มีข้อมูลสแกน ระบบจึงไม่หักขาดงานอัตโนมัติ', style: TextStyle(fontSize: 12, color: mMuted))),
                    if (d['closed'] == null && d['approval'] != 'none')
                      Padding(padding: const EdgeInsets.only(top: 8), child: Text(d['approval'] == 'approved' ? 'ผู้บริหารอนุมัติยอดนี้แล้ว' : d['approval'] == 'stale' ? 'ตัวเลขเปลี่ยนไปหลังอนุมัติ ต้องขออนุมัติใหม่' : 'ส่งขออนุมัติแล้ว รอผู้บริหาร', style: const TextStyle(fontSize: 12, color: mMuted))),
                    if ((d['rows'] as List).isNotEmpty) ...[const SizedBox(height: 12), _actions(d), errorLine(_actionError)],
                    const SizedBox(height: 12),
                    if ((d['rows'] as List).isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('ไม่มีพนักงานในงวดนี้', style: TextStyle(color: mMuted)))),
                    for (final r in (d['rows'] as List).cast<Map>()) _Row(key: ValueKey('$_month${r['id']}'), r: r, month: _month, closed: d['closed'] != null, onSaved: _load),
                  ]),
                ),
    );
  }
}

class _Row extends StatefulWidget {
  const _Row({super.key, required this.r, required this.month, required this.closed, required this.onSaved});
  final Map r;
  final String month;
  final bool closed;
  final Future<void> Function() onSaved;
  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  static const _fields = [('commission', 'ค่าคอมมิชชั่น'), ('diligence', 'เบี้ยขยัน'), ('bonus', 'โบนัส'), ('otherEarnings', 'รายได้อื่นๆ'), ('tax', 'ภาษีหัก ณ ที่จ่าย'), ('otherDeductions', 'หักอื่นๆ')];
  late final Map<String, TextEditingController> _c;
  late final TextEditingController _absent, _note;
  bool _open = false, _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final a = widget.r['adjustment'] as Map?;
    String n(dynamic v) => v == null || v == 0 ? '' : '$v';
    // Diligence starts from the employee's fixed amount unless this month's adjustment sets its own (0 is a real override).
    final dil = a?['diligence'] ?? widget.r['defaultDiligence'];
    _c = {for (final f in _fields) f.$1: TextEditingController(text: f.$1 == 'diligence' ? (dil == null ? '' : '$dil') : n(a?[f.$1]))};
    _absent = TextEditingController(text: n(a?['absentDays']));
    _note = TextEditingController(text: a?['note'] ?? '');
  }

  Future<void> _save() async {
    setState(() { _busy = true; _error = ''; });
    final r = await confirmAndSend(context, 'บันทึกรายการปรับปรุงของ ${widget.r['name']}?', 'ถ้าอนุมัติยอดไปแล้ว ต้องขออนุมัติใหม่', 'บันทึก',
        () => Api.managerPayrollAct({'action': 'adjust', 'month': widget.month, 'employee': widget.r['id'], for (final f in _fields) f.$1: _c[f.$1]!.text.trim(), 'absentDays': _absent.text.trim(), 'note': _note.text.trim()}));
    if (!mounted) return;
    setState(() { _busy = false; _error = r ?? ''; });
    if (r == '') widget.onSaved();
  }

  num _amt(Map r, String key, String prefix) {
    for (final x in (r[key] as List).cast<Map>()) { if ((x['label'] as String).startsWith(prefix)) return x['amount'] as num; }
    return 0;
  }

  /// Same order as the dashboard table: commission, salary, diligence, then deductions in red.
  Widget _summary(Map r) {
    final commission = _amt(r, 'earnings', 'ค่าคอม');
    Widget item(String label, num v, {bool red = false}) => Text('$label ${baht(v)}', style: TextStyle(fontSize: 12, color: red ? const Color(0xFFB42318) : mMuted));
    return Wrap(spacing: 10, runSpacing: 2, children: [
      item('ค่าคอม', commission),
      item('เงินเดือน', _amt(r, 'earnings', 'เงินเดือน')),
      item('เบี้ยขยัน', _amt(r, 'earnings', 'เบี้ยขยัน')),
      item('ประกันสังคม', _amt(r, 'deductions', 'ประกันสังคม'), red: true),
      item('เบิกล่วงหน้า', _amt(r, 'deductions', 'หักเบิก'), red: true),
      item('หักขาด', _amt(r, 'deductions', 'หักขาด'), red: true),
      item('หักมาสาย', _amt(r, 'deductions', 'หักมาสาย'), red: true),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: mCard(),
      child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${r['code']} · ${r['branch']}${(r['absentDays'] as int) > 0 ? ' · ขาด ${r['absentDays']} วัน' : ''}', style: const TextStyle(fontSize: 12, color: mMuted)),
                const SizedBox(height: 6),
                _summary(r),
              ])),
              Text(baht(r['net']), style: const TextStyle(fontWeight: FontWeight.w800)),
              Icon(_open ? Icons.expand_less : Icons.expand_more, color: mMuted),
            ]),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final x in (r['earnings'] as List).cast<Map>()) _line(x['label'], baht(x['amount'])),
              for (final x in (r['deductions'] as List).cast<Map>()) _line(x['label'], '-${baht(x['amount'])}', red: true),
              if (!widget.closed) ...[
                const Divider(height: 24),
                for (final f in _fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: _c[f.$1], keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: f.$2))),
                TextField(controller: _absent, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'วันขาดงาน (อัตโนมัติ ${r['autoAbsentDays']} วัน · เว้นว่างเพื่อใช้ค่าอัตโนมัติ)')),
                const SizedBox(height: 10),
                TextField(controller: _note, maxLength: 300, decoration: const InputDecoration(labelText: 'หมายเหตุ', counterText: '')),
                errorLine(_error),
                const SizedBox(height: 10),
                FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'กำลังบันทึก…' : 'บันทึกรายการปรับปรุง')),
              ],
            ]),
          ),
      ]),
    );
  }

  Widget _line(String a, String b, {bool red = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(a, style: TextStyle(fontSize: 13, color: red ? const Color(0xFFB42318) : null)), Text(b, style: TextStyle(fontSize: 13, color: red ? const Color(0xFFB42318) : null))]),
      );
}
