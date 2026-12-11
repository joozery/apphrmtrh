import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'attachment_viewer.dart';
import 'login_screen.dart';

const _card = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(14)), border: Border.fromBorderSide(BorderSide(color: Color(0xFFECECE8))));
const _muted = TextStyle(fontSize: 12, color: Color(0xFF6B6B66));
String _today() => DateTime.now().toIso8601String().substring(0, 10);

/// HR history of one employee: appraisals, warnings, salary changes, notes (dashboard "ประวัติ").
class ManagerRecordsScreen extends StatefulWidget {
  const ManagerRecordsScreen({super.key, required this.id});
  final String id;
  @override
  State<ManagerRecordsScreen> createState() => _RecordsState();
}

class _RecordsState extends State<ManagerRecordsScreen> {
  List? _rows;
  String? _error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final r = await Api.managerRecords(widget.id);
      if (mounted) setState(() { _rows = r; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'ประวัติพนักงาน',
        trailing: managerPill(),
        child: _error != null
            ? Center(child: Text(_error!))
            : _rows == null
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
                      FilledButton.icon(
                        onPressed: () async {
                          if (await openSheet(context, _RecordForm(id: widget.id)) == true) _load();
                        },
                        icon: const Icon(Icons.add), label: const Text('เพิ่มบันทึก (ประเมิน / ใบเตือน / ทั่วไป)'),
                      ),
                      const SizedBox(height: 12),
                      if (_rows!.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('ยังไม่มีประวัติ', style: TextStyle(color: Color(0xFF8A8A84))))),
                      for (final r in _rows!.cast<Map>()) Container(
                        margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12), decoration: _card,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            softBadge(r['label'] as String, const Color(0xFFF1F1EE), const Color(0xFF333333)),
                            if (r['score'] != null) Padding(padding: const EdgeInsets.only(left: 8), child: Text('${'★' * (r['score'] as int)}${'☆' * (5 - (r['score'] as int))}', style: const TextStyle(color: Color(0xFFD97706)))),
                            const Spacer(),
                            Text(thaiShort(r['date'] as String), style: _muted),
                          ]),
                          const SizedBox(height: 6),
                          Text(r['text'] as String),
                        ]),
                      ),
                    ]),
                  ),
      );
}

class _RecordForm extends StatefulWidget {
  const _RecordForm({required this.id});
  final String id;
  @override
  State<_RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<_RecordForm> {
  String _kind = 'appraisal';
  int _score = 3;
  final _text = TextEditingController();
  String _date = _today();
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await Api.managerAddRecord(widget.id, {'kind': _kind, 'date': _date, 'text': _text.text, if (_kind == 'appraisal') 'score': _score});
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) { toast(context, e.message); setState(() => _busy = false); }
    }
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('เพิ่มบันทึก', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'appraisal', label: Text('ประเมิน')), ButtonSegment(value: 'warning', label: Text('ใบเตือน')), ButtonSegment(value: 'note', label: Text('ทั่วไป'))],
          selected: {_kind}, onSelectionChanged: (s) => setState(() => _kind = s.first),
        ),
        if (_kind == 'appraisal') ...[
          const SizedBox(height: 10),
          Row(children: [for (var i = 1; i <= 5; i++) IconButton(onPressed: () => setState(() => _score = i), icon: Icon(i <= _score ? Icons.star : Icons.star_border, color: const Color(0xFFD97706)))]),
        ],
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            final d = await showDatePicker(context: context, initialDate: DateTime.parse(_date), firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 1)));
            if (d != null) setState(() => _date = d.toIso8601String().substring(0, 10));
          },
          child: Text('วันที่ ${thaiDate(_date)}'),
        ),
        const SizedBox(height: 8),
        TextField(controller: _text, maxLines: 4, maxLength: 1000, decoration: const InputDecoration(labelText: 'รายละเอียด', border: OutlineInputBorder())),
        FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'กำลังบันทึก…' : 'บันทึก')),
      ]);
}

/// HR-only files of one employee (contract, ID copy, certificates).
class ManagerEmployeeDocsScreen extends StatefulWidget {
  const ManagerEmployeeDocsScreen({super.key, required this.id});
  final String id;
  @override
  State<ManagerEmployeeDocsScreen> createState() => _DocsState();
}

class _DocsState extends State<ManagerEmployeeDocsScreen> {
  List? _rows;
  String? _error;
  bool _busy = false;
  static const _kinds = {'contract': 'สัญญาจ้าง', 'idcopy': 'สำเนาบัตรประชาชน/ทะเบียนบ้าน', 'certificate': 'วุฒิการศึกษา/ใบรับรอง', 'other': 'อื่นๆ'};
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final r = await Api.managerEmployeeDocs(widget.id);
      if (mounted) setState(() { _rows = r; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _add() async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.all(14), child: Text('ประเภทเอกสาร', style: TextStyle(fontWeight: FontWeight.w800))),
        for (final e in _kinds.entries) ListTile(title: Text(e.value), onTap: () => Navigator.pop(c, e.key)),
      ])),
    );
    if (kind == null || !mounted) return;
    final src = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('ถ่ายรูป'), onTap: () => Navigator.pop(c, 'camera')),
        ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('เลือกรูปจากแกลเลอรี'), onTap: () => Navigator.pop(c, 'gallery')),
        ListTile(leading: const Icon(Icons.picture_as_pdf_outlined), title: const Text('เลือกไฟล์ PDF'), onTap: () => Navigator.pop(c, 'pdf')),
      ])),
    );
    if (src == null) return;
    String? path;
    if (src == 'pdf') {
      final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
      if (r.isNotEmpty) path = r.first.path;
    } else {
      final x = await ImagePicker().pickImage(source: src == 'camera' ? ImageSource.camera : ImageSource.gallery, maxWidth: 2000, maxHeight: 2000, imageQuality: 85);
      path = x?.path;
    }
    if (path == null) return;
    setState(() => _busy = true);
    try {
      await Api.managerUpload('manager/employees/${widget.id}/documents', path, {'kind': kind});
      await _load();
      if (mounted) toast(context, 'อัปโหลดแล้ว');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Map d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('ลบเอกสาร?'), content: Text('${d['title']} (${d['name']})'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('ลบ'))],
      ),
    );
    if (ok != true) return;
    try {
      await Api.managerDeleteEmployeeDoc(widget.id, d['id'] as String);
      _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'เอกสารพนักงาน',
        trailing: managerPill(),
        child: _error != null
            ? Center(child: Text(_error!))
            : _rows == null
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
                      FilledButton.icon(onPressed: _busy ? null : _add, icon: const Icon(Icons.upload_file), label: Text(_busy ? 'กำลังอัปโหลด…' : 'อัปโหลดเอกสาร')),
                      const SizedBox(height: 12),
                      if (_rows!.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('ยังไม่มีเอกสาร', style: TextStyle(color: Color(0xFF8A8A84))))),
                      for (final d in _rows!.cast<Map>()) Container(
                        margin: const EdgeInsets.only(bottom: 8), decoration: _card,
                        child: ListTile(
                          leading: Icon((d['type'] as String).startsWith('image/') ? Icons.image_outlined : Icons.picture_as_pdf_outlined),
                          title: Text(d['title'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('${d['kindLabel']} · ${d['name']}', style: _muted),
                          onTap: () => openAttachment(context, kind: 'empdoc', id: widget.id, doc: d['id'] as String),
                          trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(d)),
                        ),
                      ),
                    ]),
                  ),
      );
}

/// AI performance summary for one employee and month (uses the AI key the executive saved in the dashboard).
class ManagerAiScreen extends StatefulWidget {
  const ManagerAiScreen({super.key, this.id});
  /// Employee id; null = AI summary of the whole payroll month.
  final String? id;
  @override
  State<ManagerAiScreen> createState() => _AiState();
}

class _AiState extends State<ManagerAiScreen> {
  String _month = _today().substring(0, 7);
  Map<String, dynamic>? _d;
  bool _busy = false;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() => _d = null);
    try {
      final d = widget.id == null ? await Api.managerPayrollAi(_month) : await Api.managerAiReport(widget.id!, _month);
      if (mounted) setState(() => _d = d);
    } on ApiException catch (e) {
      if (mounted) { toast(context, e.message); setState(() => _d = {'configured': false}); }
    }
  }

  void _shift(int by) {
    final y = int.parse(_month.substring(0, 4)), m = int.parse(_month.substring(5, 7));
    final d = DateTime(y, m + by);
    setState(() => _month = '${d.year}-${d.month.toString().padLeft(2, '0')}');
    _load();
  }

  Future<void> _generate() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('สร้างรายงานด้วย AI?'),
        content: const Text('ใช้โควตาการเรียก AI ของเดือนนี้ และข้อมูลสรุป (ใช้รหัสพนักงาน ไม่ส่งชื่อ) จะถูกส่งไปยังผู้ให้บริการ AI ที่ตั้งค่าไว้'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('สร้างรายงาน'))],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final d = widget.id == null ? await Api.managerPayrollAiGenerate(_month) : await Api.managerAiGenerate(widget.id!, _month);
      if (mounted) setState(() => _d = d);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final report = d?['report'] as Map?;
    return SubPage(
      title: widget.id == null ? 'AI สรุปเงินเดือน' : 'วิเคราะห์ผลงานด้วย AI',
      trailing: managerPill(),
      child: d == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
                Text(thaiMonth(_month), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
              ]),
              if (d['configured'] != true) const Padding(padding: EdgeInsets.all(12), child: Text('ยังไม่ได้ตั้งค่า AI — ผู้บริหารตั้งค่า API key ได้ที่ HR Dashboard › ตั้งค่า › เชื่อมต่อ/API', style: _muted))
              else FilledButton.icon(onPressed: _busy ? null : _generate, icon: const Icon(Icons.auto_awesome), label: Text(_busy ? 'AI กำลังวิเคราะห์…' : report != null ? 'สร้างใหม่' : 'สร้างด้วย AI')),
              const SizedBox(height: 12),
              if (report != null) Container(
                padding: const EdgeInsets.all(14), decoration: _card,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SelectableText(report['text'] as String),
                  const SizedBox(height: 10),
                  Text('${report['provider']}/${report['model']} · เป็นข้อเสนอแนะประกอบการตัดสินใจ โปรดตรวจสอบกับข้อมูลจริงก่อนใช้', style: _muted),
                ]),
              )
              else if (d['configured'] == true) const Text('ยังไม่มีรายงานของเดือนนี้', style: _muted),
            ]),
    );
  }
}

/// The signed-in manager changes their own password, then signs in again (the old session stops working).
class ManagerChangePasswordScreen extends StatefulWidget {
  const ManagerChangePasswordScreen({super.key});
  @override
  State<ManagerChangePasswordScreen> createState() => _PwState();
}

class _PwState extends State<ManagerChangePasswordScreen> {
  final _cur = TextEditingController(), _new = TextEditingController(), _again = TextEditingController();
  bool _busy = false;
  Future<void> _save() async {
    if (_new.text != _again.text) { toast(context, 'รหัสผ่านใหม่ทั้งสองช่องไม่ตรงกัน'); return; }
    setState(() => _busy = true);
    try {
      await Api.managerChangeOwnPassword(_cur.text, _new.text);
      await Api.logout();
      if (!mounted) return;
      toast(context, 'เปลี่ยนรหัสผ่านแล้ว กรุณาเข้าสู่ระบบใหม่');
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    } on ApiException catch (e) {
      if (mounted) { toast(context, e.message); setState(() => _busy = false); }
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'เปลี่ยนรหัสผ่านของฉัน',
        trailing: managerPill(),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('บัญชี: ${Api.managerLabel}', style: _muted),
          const SizedBox(height: 12),
          TextField(controller: _cur, obscureText: true, decoration: const InputDecoration(labelText: 'รหัสผ่านปัจจุบัน', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _new, obscureText: true, decoration: const InputDecoration(labelText: 'รหัสผ่านใหม่ (อย่างน้อย 8 ตัวอักษร)', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _again, obscureText: true, decoration: const InputDecoration(labelText: 'ยืนยันรหัสผ่านใหม่', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'กำลังบันทึก…' : 'เปลี่ยนรหัสผ่าน')),
        ]),
      );
}

/// Changes an employee's profile photo from the camera or gallery.
Future<void> changeEmployeePhoto(BuildContext context, String id) async {
  final src = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('ถ่ายรูป'), onTap: () => Navigator.pop(c, ImageSource.camera)),
      ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('เลือกรูปจากแกลเลอรี'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
    ])),
  );
  if (src == null) return;
  final x = await ImagePicker().pickImage(source: src, maxWidth: 1200, maxHeight: 1200, imageQuality: 85);
  if (x == null || !context.mounted) return;
  try {
    await Api.managerUpload('manager/employees/$id/photo', x.path, {});
    if (context.mounted) toast(context, 'เปลี่ยนรูปแล้ว');
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.message);
  }
}

/// PDPA erasure of a former employee (executives only): the employee code must be typed to confirm.
Future<bool> anonymizeEmployeeFlow(BuildContext context, String id, String code) async {
  final c = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('ลบข้อมูลส่วนบุคคล (PDPA)'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('ลบชื่อ เลขบัตร บัญชีธนาคาร รูป และเอกสารของพนักงานที่ลาออกถาวร ย้อนกลับไม่ได้ (ประวัติเงินเดือนยังเก็บไว้ตามกฎหมาย)', style: TextStyle(fontSize: 13)),
        const SizedBox(height: 10),
        TextField(controller: c, decoration: InputDecoration(labelText: 'พิมพ์รหัสพนักงาน $code เพื่อยืนยัน', border: const OutlineInputBorder())),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('ยกเลิก')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('ลบถาวร', style: TextStyle(color: Color(0xFFB42318))))],
    ),
  );
  if (ok != true) return false;
  try {
    await Api.managerAnonymize(id, c.text);
    if (context.mounted) toast(context, 'ลบข้อมูลแล้ว');
    return true;
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.message);
    return false;
  }
}

/// AI provider keys, active provider and monthly call budget (executives only). Keys go to the server and only a mask comes back.
class ManagerAiSettingsScreen extends StatefulWidget {
  const ManagerAiSettingsScreen({super.key});
  @override
  State<ManagerAiSettingsScreen> createState() => _AiSettingsState();
}

class _AiSettingsState extends State<ManagerAiSettingsScreen> {
  Map<String, dynamic>? _d;
  String? _error;
  bool _busy = false;
  final _limit = TextEditingController();
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final d = await Api.managerAiSettings();
      if (mounted) setState(() { _d = d; _limit.text = '${d['limit']}'; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _act(Map<String, dynamic> body, String done) async {
    setState(() => _busy = true);
    try {
      final d = await Api.managerAiAction(body);
      if (mounted) { setState(() { _d = d; _limit.text = '${d['limit']}'; }); toast(context, done); }
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setKey(Map p) async {
    final key = TextEditingController(), model = TextEditingController(text: (p['model'] as String).isEmpty ? p['defaultModel'] as String : p['model'] as String);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(p['label'] as String),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: key, obscureText: true, decoration: const InputDecoration(labelText: 'API key', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: model, decoration: const InputDecoration(labelText: 'โมเดล', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          const Text('ระบบจะทดสอบเรียก 1 ครั้งก่อนบันทึก และเก็บแบบเข้ารหัส', style: _muted),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('ทดสอบและบันทึก'))],
      ),
    );
    if (ok == true) await _act({'action': 'save', 'provider': p['id'], 'apiKey': key.text, 'model': model.text}, 'บันทึกและทดสอบสำเร็จ');
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return SubPage(
      title: 'ตั้งค่า AI',
      trailing: managerPill(),
      child: _error != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
          : d == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
                  Text('ใช้ไปแล้วเดือนนี้ ${d['used']} ครั้ง', style: _muted),
                  const SizedBox(height: 8),
                  for (final p in (d['providers'] as List).cast<Map>()) Container(
                    margin: const EdgeInsets.only(bottom: 8), decoration: _card,
                    child: ListTile(
                      leading: Icon(d['active'] == p['id'] ? Icons.radio_button_checked : Icons.radio_button_off, color: p['configured'] == true ? null : Colors.grey),
                      title: Text(p['label'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(p['configured'] == true ? '${p['mask']} · ${p['model']}' : 'ยังไม่ได้ตั้งค่า', style: _muted),
                      onTap: p['configured'] == true && d['active'] != p['id'] && !_busy ? () => _act({'action': 'options', 'active': p['id'], 'limit': int.tryParse(_limit.text) ?? d['limit']}, 'เปลี่ยนผู้ให้บริการแล้ว') : null,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.key), onPressed: _busy ? null : () => _setKey(p)),
                        if (p['configured'] == true) IconButton(icon: const Icon(Icons.delete_outline), onPressed: _busy ? null : () => _act({'action': 'remove', 'provider': p['id']}, 'ลบ API key แล้ว')),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: _limit, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'โควตาการเรียก AI ต่อเดือน (0 = ไม่จำกัด)', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _busy || d['active'] == null ? null : () => _act({'action': 'options', 'active': d['active'], 'limit': int.tryParse(_limit.text) ?? -1}, 'บันทึกโควตาแล้ว'),
                    child: const Text('บันทึกโควตา'),
                  ),
                  const SizedBox(height: 14),
                  const Text('Push (Firebase/Apple) และเครื่องสแกนนิ้ว ตั้งค่าที่ HR Dashboard เพราะเป็นไฟล์ลับขนาดใหญ่', style: _muted),
                ]),
    );
  }
}

/// Push notifications (Firebase / Apple) and fingerprint scanners (executives only). Secrets are write-only.
class ManagerPushScannerScreen extends StatefulWidget {
  const ManagerPushScannerScreen({super.key});
  @override
  State<ManagerPushScannerScreen> createState() => _PushState();
}

class _PushState extends State<ManagerPushScannerScreen> {
  Map<String, dynamic>? _d;
  String? _error;
  bool _busy = false;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final d = await Api.managerIntegrations();
      if (mounted) setState(() { _d = d; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<Map<String, dynamic>?> _act(Map<String, dynamic> body, String done) async {
    setState(() => _busy = true);
    try {
      final d = await Api.managerIntegrationAction(body);
      if (mounted) { setState(() => _d = d); toast(context, done); }
      return d;
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<List<String>?> _form(String title, List<(String, int)> fields, {bool sandbox = false}) async {
    final cs = [for (final _ in fields) TextEditingController()];
    var sb = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final (i, f) in fields.indexed) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: cs[i], maxLines: f.$2, minLines: 1, decoration: InputDecoration(labelText: f.$1, border: const OutlineInputBorder()))),
          if (sandbox) SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Sandbox (ทดสอบ)'), value: sb, onChanged: (v) => set(() => sb = v)),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('บันทึก'))],
      )),
    );
    if (ok != true) return null;
    return [for (final c in cs) c.text, if (sandbox) '$sb'];
  }

  Widget _section(String title, String status, List<Widget> actions) => Container(
        margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), decoration: _card, width: double.infinity,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(status, style: _muted),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: actions),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final fcm = d?['fcm'] as Map?, apns = d?['apns'] as Map?;
    return SubPage(
      title: 'Push และเครื่องสแกน',
      trailing: managerPill(),
      child: _error != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
          : d == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
                  _section('Firebase (Push ฝั่ง Android)', fcm == null ? 'ยังไม่ได้ตั้งค่า' : 'โปรเจกต์ ${fcm['projectId']}\n${fcm['clientEmail']}', [
                    FilledButton(onPressed: _busy ? null : () async {
                      final v = await _form('วางเนื้อหาไฟล์ service account (JSON)', [('JSON', 8)]);
                      if (v != null) _act({'action': 'saveFcm', 'json': v[0]}, 'บันทึก Firebase แล้ว');
                    }, child: Text(fcm == null ? 'ตั้งค่า' : 'เปลี่ยน')),
                    if (fcm != null) OutlinedButton(onPressed: _busy ? null : () => _act({'action': 'removeFcm'}, 'ลบแล้ว'), child: const Text('ลบ')),
                  ]),
                  _section('Apple Push (APNs)', apns == null ? 'ยังไม่ได้ตั้งค่า' : '${apns['bundleId']} · Key ${apns['keyId']} · Team ${apns['teamId']}${apns['sandbox'] == true ? ' · sandbox' : ''}', [
                    FilledButton(onPressed: _busy ? null : () async {
                      final v = await _form('Apple Push', [('เนื้อหาไฟล์ .p8', 6), ('Key ID (10 หลัก)', 1), ('Team ID (10 หลัก)', 1), ('Bundle ID', 1)], sandbox: true);
                      if (v != null) _act({'action': 'saveApns', 'p8': v[0], 'keyId': v[1], 'teamId': v[2], 'bundleId': v[3], 'sandbox': v[4] == 'true'}, 'บันทึก Apple Push แล้ว');
                    }, child: Text(apns == null ? 'ตั้งค่า' : 'เปลี่ยน')),
                    if (apns != null) OutlinedButton(onPressed: _busy ? null : () => _act({'action': 'removeApns'}, 'ลบแล้ว'), child: const Text('ลบ')),
                  ]),
                  _section('เครื่องสแกนนิ้ว/ใบหน้า', 'Endpoint: ${d['origin']}/api/scanner', [
                    FilledButton(onPressed: _busy ? null : () async {
                      final v = await _form('เพิ่มเครื่องสแกน', [('ชื่อเครื่อง เช่น สาขาลาดพร้าว', 1)]);
                      if (v == null) return;
                      final r = await _act({'action': 'addScanner', 'name': v[0]}, 'สร้างเครื่องแล้ว');
                      if (r != null && r['secret'] != null && context.mounted) {
                        await showDialog<void>(context: context, builder: (c) => AlertDialog(
                          title: const Text('รหัสเครื่อง (แสดงครั้งเดียว)'),
                          content: SelectableText(r['secret'] as String),
                          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('คัดลอกไว้แล้ว'))],
                        ));
                      }
                    }, child: const Text('เพิ่มเครื่อง')),
                  ]),
                  for (final s in (d['scanners'] as List).cast<Map>()) Container(
                    margin: const EdgeInsets.only(bottom: 8), decoration: _card,
                    child: ListTile(
                      title: Text(s['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(s['lastSeen'] == null ? 'ยังไม่เคยส่งข้อมูล' : 'ล่าสุด ${s['lastSeen']}', style: _muted),
                      trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: _busy ? null : () => _act({'action': 'removeScanner', 'id': s['id']}, 'ลบเครื่องแล้ว')),
                    ),
                  ),
                ]),
    );
  }
}
