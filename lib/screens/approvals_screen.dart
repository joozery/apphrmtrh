import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'attachment_viewer.dart';

const _leaveType = {'annual': 'ลาพักร้อน', 'sick': 'ลาป่วย', 'personal': 'ลากิจ', 'other': 'ลาอื่นๆ'};
const _reqKind = {'advance': 'เบิกเงินล่วงหน้า', 'slip': 'สลิปเงินเดือนย้อนหลัง', 'certificate': 'หนังสือรับรอง', 'punch': 'ขอแก้ไขเวลาลงเวลา'};
const _cert = {'work': 'หนังสือรับรองการทำงาน', 'salary': 'หนังสือรับรองเงินเดือน'};
const _kindOfTab = {'leave': 'leave', 'requests': 'request', 'tasks': 'task'};

/// Approve / reject leaves, requests and submitted tasks (web /m/approvals).
class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});
  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  String _tab = 'leave', _q = '', _type = '';
  bool _done = false;
  Map<String, dynamic>? _data;
  String? _error;
  bool _busy = false;

  @override
  void initState() { super.initState(); approvalsTab.addListener(_onTab); _load(); }
  @override
  void dispose() { approvalsTab.removeListener(_onTab); super.dispose(); }
  void _onTab() { final t = approvalsTab.value; if (t != null && mounted) { approvalsTab.value = null; _pick(t, false); } }

  Future<void> _load() async {
    try {
      final d = await Api.managerApprovals(_tab, _done);
      if (mounted) setState(() { _data = d; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _pick(String tab, bool done) {
    setState(() { if (tab != _tab) _type = ''; _tab = tab; _done = done; _data = null; });
    _load();
  }

  Future<void> _decide(Map row, String decision, String title, String hint) async {
    String note = '';
    if (decision == 'approved') {
      final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
        title: Text(title), content: Text(hint),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')), TextButton(onPressed: () => Navigator.pop(c, true), child: Text(_tab == 'tasks' ? 'ผ่าน' : 'อนุมัติ'))],
      ));
      if (ok != true) return;
    } else {
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
        title: Text(_tab == 'tasks' ? 'ส่งกลับ' : 'ไม่อนุมัติ'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('ระบุเหตุผลให้พนักงานทราบ (ไม่บังคับ)', style: TextStyle(fontSize: 13, color: mutedText)),
          const SizedBox(height: 10),
          TextField(controller: ctrl, maxLength: 300, autofocus: true, decoration: const InputDecoration(hintText: 'เช่น ช่วงนี้งานเยอะ')),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')), TextButton(onPressed: () => Navigator.pop(c, true), child: Text('ยืนยัน${_tab == 'tasks' ? 'ส่งกลับ' : 'ไม่อนุมัติ'}', style: const TextStyle(color: Color(0xFFCD2B31))))],
      ));
      if (ok != true) return;
      note = ctrl.text;
    }
    setState(() => _busy = true);
    try {
      await Api.managerDecide(_kindOfTab[_tab]!, row['id'] as String, decision, note);
      if (mounted) toast(context, decision == 'approved' ? 'บันทึกแล้ว' : 'ปฏิเสธแล้ว');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    _load();
  }

  Widget _chip(String label, bool on, VoidCallback tap, {int? count}) => GestureDetector(
        onTap: tap,
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(color: on ? brandInk : Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: on ? brandInk : const Color(0xFFE2E2DC))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? brandYellow : const Color(0xFF41434A))),
            if (count != null) Padding(padding: const EdgeInsets.only(left: 6), child: Opacity(opacity: .7, child: Text('$count', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? brandYellow : const Color(0xFF41434A))))),
          ]),
        ),
      );

  Widget _card(Map r) {
    final pending = r['status'] == 'pending' || r['status'] == 'submitted';
    final kv = <Widget>[];
    String title = '', hint = 'พนักงานจะเห็นผลในแอปทันที และตัดสินใหม่ไม่ได้', who = r['who'] as String, meta = '';
    if (_tab == 'leave') {
      title = 'อนุมัติ${_leaveType[r['type']]} ${r['days']} วัน?';
      hint = 'ระบบจะเช็กสิทธิ์วันลาก่อนอนุมัติ พนักงานจะเห็นผลทันที';
      meta = '${_leaveType[r['type']]} · ${r['days']} วัน';
      kv.add(Text(r['endDate'] != r['startDate'] ? '${thaiShort(r['startDate'])} – ${thaiShort(r['endDate'])}' : thaiShort(r['startDate']), style: const TextStyle(fontSize: 14)));
      if ((r['reason'] ?? '') != '') kv.add(_meta('เหตุผล: ${r['reason']}'));
      if (r['attachment'] == true) kv.add(attachmentButton(context, 'ดูไฟล์แนบ: ${r['attachmentName'] ?? 'ใบรับรองแพทย์'}', kind: 'leave', id: r['id'] as String));
    } else if (_tab == 'requests') {
      final k = r['kind'] as String;
      title = 'อนุมัติ${_reqKind[k]}?';
      if (k == 'advance') hint = 'ยอดจะถูกหักจากเงินเดือนงวดนี้ แนบสลิปโอนได้หลังอนุมัติ (แท็บตัดสินแล้ว)';
      meta = _reqKind[k] ?? k;
      if (k == 'advance') kv.add(Text(baht(r['amount'] ?? 0), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)));
      if (k == 'slip') kv.add(Text('สลิปเดือน ${r['month'] != null ? thaiMonth(r['month']) : '–'}'));
      if (k == 'certificate') kv.add(Text(_cert[r['certKind']] ?? ''));
      if (k == 'punch') kv.add(Text('${r['fixDate'] != null ? thaiShort(r['fixDate']) : ''} · เข้า ${r['fixIn']}${r['fixOut'] != null ? ' ออก ${r['fixOut']}' : ''}'));
      if ((r['note'] ?? '') != '') kv.add(_meta('${r['note']}'));
    } else {
      title = 'ตรวจผ่านและปิดงาน?';
      hint = 'งานจะถูกปิดเป็นเสร็จแล้ว';
      kv.add(_meta('กำหนด ${thaiShort(r['dueDate'])}'));
      if ((r['submitNote'] ?? '') != '') kv.add(_meta('พนักงานแจ้ง: ${r['submitNote']}'));
      final files = (r['files'] as List?) ?? const [];
      for (var i = 0; i < files.length; i++) { kv.add(attachmentButton(context, '${files[i]['name']}', kind: 'task', id: r['id'] as String, n: i)); }
      if ((r['reviewNote'] ?? '') != '') kv.add(_meta('ผลตรวจ: ${r['reviewNote']}'));
    }
    if (_tab != 'tasks' && (r['decisionNote'] ?? '') != '') kv.add(_meta('หมายเหตุ: ${r['decisionNote']}'));
    final status = r['status'] as String;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECECE8))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_tab == 'tasks' ? r['title'] as String : who, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            if (_tab == 'tasks') _meta(who) else _meta(meta),
          ])),
          const SizedBox(width: 8),
          if (pending) softBadge('รออนุมัติ', const Color(0xFFFFF3D0), const Color(0xFF9A6700)) else if (_tab == 'tasks') softBadge('เสร็จแล้ว', const Color(0xFFE4F6EC), const Color(0xFF218358)) else statusChip(status),
        ]),
        for (final w in kv) Padding(padding: const EdgeInsets.only(top: 10), child: w),
        if (_tab == 'requests' && r['kind'] == 'advance' && status == 'approved')
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: OutlinedButton.icon(
              onPressed: _busy ? null : () => _attach(r),
              icon: const Icon(Icons.attach_file, size: 18),
              label: Text(r['proof'] == true ? 'เปลี่ยนสลิปโอนเงิน (แนบแล้ว)' : 'แนบสลิปโอนเงิน'),
            ),
          ),
        if (pending) Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(children: [
            Expanded(child: FilledButton(onPressed: _busy ? null : () => _decide(r, 'approved', title, hint), style: FilledButton.styleFrom(minimumSize: const Size(0, 44)), child: Text(_tab == 'tasks' ? 'ผ่าน' : 'อนุมัติ'))),
            const SizedBox(width: 8),
            Expanded(child: FilledButton(onPressed: _busy ? null : () => _decide(r, 'rejected', title, hint), style: FilledButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: const Color(0xFFFDE8E8), foregroundColor: const Color(0xFFCD2B31)), child: Text(_tab == 'tasks' ? 'ส่งกลับ' : 'ไม่อนุมัติ'))),
          ]),
        ),
      ]),
    );
  }

  Future<void> _attach(Map r) async {
    final pick = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf']);
    if (pick.isEmpty || pick.first.path == null) return;
    setState(() => _busy = true);
    try {
      await Api.managerAttachProof(r['id'] as String, pick.first.path!);
      if (mounted) toast(context, 'แนบสลิปแล้ว พนักงานเปิดดูได้ในแอป');
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _meta(String t) => Padding(padding: const EdgeInsets.only(top: 1), child: Text(t, style: const TextStyle(fontSize: 12, color: Color(0xFF6B6B66))));

  @override
  Widget build(BuildContext context) {
    final counts = (_data?['counts'] as Map?) ?? const {};
    final allRows = (_data?['rows'] as List?)?.cast<Map>() ?? const [];
    final q = _q.trim().toLowerCase();
    final rows = allRows.where((r) => (_type.isEmpty || (_tab == 'leave' ? r['type'] : r['kind']) == _type) && (q.isEmpty || '${r['who']} ${r['title'] ?? ''}'.toLowerCase().contains(q))).toList();
    final types = _tab == 'leave'
        ? const [('', 'ทุกประเภท'), ('sick', 'ลาป่วย'), ('personal', 'ลากิจ'), ('other', 'ลาอื่นๆ')]
        : _tab == 'requests'
            ? const [('', 'ทุกประเภท'), ('advance', 'เบิกเงินล่วงหน้า'), ('slip', 'สลิปย้อนหลัง'), ('certificate', 'หนังสือรับรอง'), ('punch', 'แก้เวลาลงเวลา')]
            : const <(String, String)>[];
    final empty = _done ? 'ยังไม่มีรายการที่ตัดสินแล้ว' : 'ไม่มีรายการรออนุมัติ 🎉';
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        const Text('อนุมัติ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const Padding(padding: EdgeInsets.only(top: 2, bottom: 14), child: Text('ใบลา คำขอ และงานที่ส่งตรวจ', style: TextStyle(fontSize: 13, color: Color(0xFF6B6B66)))),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _chip('ใบลา', _tab == 'leave', () => _pick('leave', _done), count: counts['leave']),
          _chip('คำขอ', _tab == 'requests', () => _pick('requests', _done), count: counts['request']),
          _chip('งาน', _tab == 'tasks', () => _pick('tasks', _done), count: counts['task']),
        ])),
        const SizedBox(height: 10),
        Row(children: [_chip('รออนุมัติ', !_done, () => _pick(_tab, false)), _chip('ตัดสินแล้ว', _done, () => _pick(_tab, true))]),
        const SizedBox(height: 10),
        TextField(onChanged: (v) => setState(() => _q = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search, size: 20), hintText: 'ค้นหาชื่อพนักงาน', isDense: true)),
        if (types.isNotEmpty) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: DropdownButtonFormField<String>(key: ValueKey(_tab), initialValue: _type, isDense: true, items: [for (final t in types) DropdownMenuItem(value: t.$1, child: Text(t.$2))], onChanged: (v) => setState(() => _type = v ?? '')),
        ),
        const SizedBox(height: 14),
        if (_error != null) Padding(padding: const EdgeInsets.all(28), child: Center(child: Text(_error!, style: const TextStyle(color: Color(0xFFA32B39)))))
        else if (_data == null) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else if (rows.isEmpty) Padding(padding: const EdgeInsets.all(28), child: Center(child: Text(empty, style: const TextStyle(color: Color(0xFF8A8A84)))))
        else for (final r in rows) _card(r),
      ]),
    );
  }
}
