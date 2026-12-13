import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/widgets.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';

const leaveTypes = {'annual': 'ลาพักร้อน', 'sick': 'ลาป่วย', 'personal': 'ลากิจ', 'other': 'ลาอื่นๆ'};

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});
  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  Map<String, dynamic>? _leaves;
  List<Map>? _requests;
  String? _error;

  @override
  void initState() { super.initState(); _load(); requestsTab.addListener(_onTab); _onTab(); }

  void _onTab() {
    final t = requestsTab.value;
    if (t != null) { _tabs.index = t; requestsTab.value = null; }
  }

  @override
  void dispose() { requestsTab.removeListener(_onTab); _tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final r = await Future.wait([Api.leaves(), Api.requests()]);
      if (mounted) setState(() { _leaves = r[0] as Map<String, dynamic>; _requests = (r[1] as List).cast<Map>(); _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _open(Widget form) async {
    if (await openSheet(context, form) == true) { _load(); if (mounted) toast(context, 'ส่งคำขอแล้ว'); }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
          const Align(alignment: Alignment.centerLeft, child: PageTitle('ลา / เบิก')),
          TabBar(controller: _tabs, tabs: const [Tab(text: 'เบิกเงินล่วงหน้า'), Tab(text: 'ลางาน'), Tab(text: 'แก้เวลา')]),
          Expanded(
            child: _error != null
                ? Center(child: Text(_error!))
                : _leaves == null
                    ? const Center(child: CircularProgressIndicator(color: brandInk))
                    : TabBarView(controller: _tabs, children: [_advanceTab(), _leaveTab(), _fixTab()]),
          ),
        ]);

  Widget _list(List<Widget> children) => RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: children));
  Widget _empty(String t) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(t, style: const TextStyle(fontSize: 14, color: mutedText))));
  Widget _row(String title, String sub, String status) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Card(child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 12, color: mutedText)),
          ])),
          statusChip(status),
        ]),
      )));

  Widget _advanceTab() {
    final rows = _requests!.where((r) => r['kind'] == 'advance').toList();
    return _list([
      const InfoCallout('ยอดที่อนุมัติจะถูกหักจากเงินเดือนงวดนี้อัตโนมัติ'),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: () => _open(const _AdvanceForm()), icon: const Icon(LucideIcons.plus, size: 16), label: const Text('ขอเบิกเงิน')),
      const SizedBox(height: 12),
      if (rows.isEmpty) _empty('ยังไม่มีรายการเบิก'),
      for (final r in rows) _row(baht(r['amount'] as num), [_d(r['createdAt']), if (r['note'] != null && '${r['note']}'.isNotEmpty) '${r['note']}'].join(' · '), '${r['status']}'),
    ]);
  }

  Widget _fixTab() {
    final rows = _requests!.where((r) => r['kind'] == 'punch').toList();
    return _list([
      const InfoCallout('ลืมสแกนหรือเวลาผิด? ส่งคำขอให้ HR แก้ไขเวลาเข้า-ออกงานย้อนหลังได้ไม่เกิน 30 วัน'),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: () => _open(const _FixForm()), icon: const Icon(LucideIcons.plus, size: 16), label: const Text('ขอแก้ไขเวลา')),
      const SizedBox(height: 12),
      if (rows.isEmpty) _empty('ยังไม่มีคำขอแก้ไขเวลา'),
      for (final r in rows) _row('${r['fixIn']}${r['fixOut'] != null ? '–${r['fixOut']}' : ''}', [if (r['fixDate'] != null) '${r['fixDate']}', if (r['note'] != null) '${r['note']}'].join(' · '), '${r['status']}'),
    ]);
  }

  String _d(dynamic iso) => '$iso'.substring(0, 10);

  Widget _leaveTab() {
    final quota = (_leaves!['quota'] as List).cast<Map>();
    final leaves = (_leaves!['leaves'] as List).cast<Map>();
    return _list([
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('สิทธิ์วันลาปีนี้', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final q in quota.where((q) => q['type'] != 'annual')) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
          Expanded(child: Text(leaveTypes['${q['type']}'] ?? '${q['type']}')),
          Text(q['quota'] == 0 ? 'ใช้แล้ว ${q['used']} วัน' : 'เหลือ ${((q['quota'] as num) - (q['used'] as num)).clamp(0, 999)} / ${q['quota']} วัน', style: const TextStyle(fontWeight: FontWeight.w700)),
        ])),
      ]))),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: () => _open(const _LeaveForm()), icon: const Icon(LucideIcons.plus, size: 16), label: const Text('ขอลา')),
      const SizedBox(height: 12),
      if (leaves.isEmpty) _empty('ยังไม่มีใบลา'),
      for (final l in leaves) _row('${leaveTypes[l['type']]} · ${l['days']} วัน', '${l['startDate']} – ${l['endDate']}  ${l['reason']}', '${l['status']}'),
    ]);
  }
}

Widget _sheetTitle(BuildContext c, String t) => Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)));

mixin _Submit<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? error;
  Future<void> send(Future<void> Function() call) async {
    setState(() { busy = true; error = null; });
    try {
      await call();
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget errorText() => error == null ? const SizedBox() : Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: const TextStyle(color: Color(0xFFCD2B31), fontSize: 13)));
}

class _AdvanceForm extends StatefulWidget {
  const _AdvanceForm();
  @override
  State<_AdvanceForm> createState() => _AdvanceFormState();
}

class _AdvanceFormState extends State<_AdvanceForm> with _Submit {
  final _amount = TextEditingController(), _note = TextEditingController();
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _sheetTitle(context, 'ขอเบิกเงินล่วงหน้า'),
        TextField(controller: _amount, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'จำนวนเงิน (บาท)')),
        const SizedBox(height: 12),
        TextField(controller: _note, decoration: const InputDecoration(hintText: 'เหตุผล')),
        errorText(),
        const SizedBox(height: 16),
        FilledButton(onPressed: busy ? null : () => send(() => Api.submitRequest({'kind': 'advance', 'amount': int.tryParse(_amount.text) ?? 0, 'note': _note.text})), child: Text(busy ? 'กำลังส่ง…' : 'ส่งคำขอ')),
      ]);
}

class _FixForm extends StatefulWidget {
  const _FixForm();
  @override
  State<_FixForm> createState() => _FixFormState();
}

class _FixFormState extends State<_FixForm> with _Submit {
  DateTime _date = DateTime.now();
  String _in = '08:30', _out = '';
  final _reason = TextEditingController();

  Future<void> _time(bool isIn) async {
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 8, minute: 30));
    if (t != null) setState(() { final s = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}'; isIn ? _in = s : _out = s; });
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _sheetTitle(context, 'ขอแก้ไขเวลาลงเวลา'),
        OutlinedButton(onPressed: () async {
          final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime.now().subtract(const Duration(days: 30)), lastDate: DateTime.now());
          if (d != null) setState(() => _date = d);
        }, child: Text(_th(_date))),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => _time(true), child: Text('เข้า $_in'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(onPressed: () => _time(false), child: Text(_out.isEmpty ? 'ออก (ถ้ามี)' : 'ออก $_out'))),
        ]),
        const SizedBox(height: 12),
        TextField(controller: _reason, decoration: const InputDecoration(hintText: 'เหตุผล เช่น ลืมสแกนเข้างาน')),
        errorText(),
        const SizedBox(height: 16),
        FilledButton(onPressed: busy ? null : () => send(() => Api.submitRequest({'kind': 'punch', 'date': DateFormat('yyyy-MM-dd').format(_date), 'checkIn': _in, 'checkOut': _out, 'reason': _reason.text})), child: Text(busy ? 'กำลังส่ง…' : 'ส่งคำขอ')),
      ]);
}

class _LeaveForm extends StatefulWidget {
  const _LeaveForm();
  @override
  State<_LeaveForm> createState() => _LeaveFormState();
}

class _LeaveFormState extends State<_LeaveForm> with _Submit {
  String _type = 'personal';
  DateTime _start = DateTime.now(), _end = DateTime.now();
  final _reason = TextEditingController();
  final _f = DateFormat('yyyy-MM-dd');
  String? _filePath, _fileName;

  /// Photos are scaled down (long side 2000px, JPEG) so they stay under the server's 4 MB limit.
  Future<void> _attach() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('ถ่ายรูป'), onTap: () => Navigator.pop(c, 'camera')),
        ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('เลือกรูปจากเครื่อง'), onTap: () => Navigator.pop(c, 'gallery')),
        ListTile(leading: const Icon(Icons.picture_as_pdf_outlined), title: const Text('เลือกไฟล์ PDF'), onTap: () => Navigator.pop(c, 'pdf')),
      ])),
    );
    if (choice == null) return;
    if (choice == 'pdf') {
      final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
      if (r.isNotEmpty && r.first.path != null) setState(() { _filePath = r.first.path; _fileName = r.first.name; });
    } else {
      final x = await ImagePicker().pickImage(source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery, maxWidth: 2000, maxHeight: 2000, imageQuality: 85);
      if (x != null) setState(() { _filePath = x.path; _fileName = x.name; });
    }
  }

  Future<void> _pick(bool start) async {
    final d = await showDatePicker(context: context, initialDate: start ? _start : _end, firstDate: DateTime.now().subtract(const Duration(days: 7)), lastDate: DateTime.now().add(const Duration(days: 366)));
    if (d == null) return;
    setState(() { if (start) { _start = d; if (_end.isBefore(d)) _end = d; } else { _end = d; } });
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _sheetTitle(context, 'ขอลางาน'),
        DropdownButtonFormField<String>(
          initialValue: _type,
          items: [for (final e in leaveTypes.entries.where((e) => e.key != 'annual')) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() => _type = v ?? 'personal'),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => _pick(true), child: Text('เริ่ม ${_th(_start)}'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(onPressed: () => _pick(false), child: Text('ถึง ${_th(_end)}'))),
        ]),
        const SizedBox(height: 12),
        TextField(controller: _reason, maxLines: 2, decoration: const InputDecoration(hintText: 'เหตุผล')),
        const SizedBox(height: 12),
        Text(_type == 'sick' ? 'ใบรับรองแพทย์ (ลาป่วย 2 วันขึ้นไปต้องแนบ)' : 'รูปใบลา (ถ้ามี)', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: _attach,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          icon: Icon(_fileName == null ? Icons.upload_file : Icons.check_circle, size: 20),
          label: Text(_fileName == null ? (_type == 'sick' ? 'อัปโหลดใบรับรองแพทย์' : 'อัปโหลดรูปใบลา') : 'เปลี่ยนไฟล์'),
        ),
        if (_fileName != null) Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            const Icon(Icons.attach_file, size: 16),
            const SizedBox(width: 4),
            Expanded(child: Text(_fileName!, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
            TextButton(onPressed: () => setState(() { _filePath = null; _fileName = null; }), child: const Text('ลบ')),
          ]),
        ),
        if (_type == 'sick' && _fileName == null && _end.difference(_start).inDays >= 1)
          const Padding(padding: EdgeInsets.only(top: 6), child: Text('ลาป่วยหลายวัน กรุณาอัปโหลดใบรับรองแพทย์ก่อนส่ง', style: TextStyle(fontSize: 12, color: Color(0xFFB42318)))),
        errorText(),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy ? null : () => send(() {
            final fields = {'type': _type, 'startDate': _f.format(_start), 'endDate': _f.format(_end), 'reason': _reason.text};
            return _filePath == null ? Api.submitLeave(fields) : Api.submitLeaveWithFile(fields, _filePath!);
          }),
          child: Text(busy ? 'กำลังส่ง…' : 'ส่งใบลา'),
        ),
      ]);
}

/// Short Thai date for pickers, e.g. 9 ธ.ค. 2569.
const _shortMonths = ['ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', 'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'];
String _th(DateTime d) => '${d.day} ${_shortMonths[d.month - 1]} ${d.year + 543}';
