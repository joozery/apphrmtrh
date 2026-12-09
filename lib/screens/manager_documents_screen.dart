import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'manager_announcements_screen.dart' show confirmDialog;
import 'manager_forms.dart';

/// Letterhead, signer and wording of certificates / payslips — central template or per branch (web /m/documents).
class ManagerDocumentsScreen extends StatefulWidget {
  const ManagerDocumentsScreen({super.key});
  @override
  State<ManagerDocumentsScreen> createState() => _State();
}

class _State extends State<ManagerDocumentsScreen> {
  static const _keys = ['companyName', 'companyAddress', 'taxId', 'phone', 'signerName', 'signerTitle', 'certWorkTitle', 'certWorkBody', 'certSalaryTitle', 'certSalaryBody', 'slipTitle', 'slipFooter', 'receiverLabel', 'payerLabel'];
  final _c = {for (final k in _keys) k: TextEditingController()};
  Map<String, dynamic>? _d;
  String _branch = '', _error = '', _loadError = '';
  String? _logoPath, _sigPath;
  bool _removeLogo = false, _removeSig = false, _busy = false;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  Future<void> _load(String branch) async {
    try {
      final d = await Api.managerDocuments(branch);
      final cert = d['certificate'] as Map, slip = d['slip'] as Map, co = d['company'] as Map, sg = d['signer'] as Map;
      final v = {
        'companyName': co['name'], 'companyAddress': co['address'], 'taxId': co['taxId'], 'phone': co['phone'], 'signerName': sg['name'], 'signerTitle': sg['title'],
        'certWorkTitle': cert['work']['title'], 'certWorkBody': cert['work']['body'], 'certSalaryTitle': cert['salary']['title'], 'certSalaryBody': cert['salary']['body'],
        'slipTitle': slip['title'], 'slipFooter': slip['footer'], 'receiverLabel': slip['receiverLabel'], 'payerLabel': slip['payerLabel'],
      };
      for (final k in _keys) { _c[k]!.text = '${v[k] ?? ''}'; }
      if (mounted) setState(() { _d = d; _branch = d['branchId']; _logoPath = _sigPath = null; _removeLogo = _removeSig = false; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    }
  }

  Future<String?> _pick() async {
    final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['jpg', 'jpeg', 'png', 'webp']);
    return r.isNotEmpty ? r.first.path : null;
  }

  Future<void> _save() async {
    setState(() { _busy = true; _error = ''; });
    final r = await confirmAndSend(
      context,
      'บันทึกการตั้งค่าเอกสาร?',
      _branch.isEmpty ? 'เอกสารที่พนักงานเปิดต่อจากนี้จะใช้ค่าใหม่ทันที' : 'เทมเพลตเฉพาะสาขานี้จะถูกสร้าง/อัปเดต และใช้กับพนักงานของสาขาทันที',
      'บันทึก',
      () => Api.managerSaveDocuments({
        'branchId': _branch,
        for (final k in _keys) k: _c[k]!.text,
        if (_removeLogo) 'removeLogo': 'on',
        if (_removeSig) 'removeSignature': 'on',
      }, logoPath: _logoPath, signaturePath: _sigPath),
    );
    if (!mounted) return;
    if (r == '') { toast(context, 'บันทึกแล้ว'); await _load(_branch); if (mounted) setState(() => _busy = false); return; }
    setState(() { _busy = false; _error = r ?? ''; });
  }

  Future<void> _reset() async {
    final branch = _branch.isNotEmpty;
    if (!await confirmDialog(context, branch ? 'กลับไปใช้เทมเพลตกลาง?' : 'คืนค่าเริ่มต้นทั้งหมด?', branch ? 'เทมเพลตเฉพาะสาขานี้จะถูกลบ พนักงานของสาขาจะใช้แบบกลาง' : 'ข้อความเอกสารกลับเป็นแบบมาตรฐาน และโลโก้/ลายเซ็นที่อัปโหลดไว้จะถูกลบ', branch ? 'ใช้แบบกลาง' : 'คืนค่า', danger: true)) return;
    try {
      await Api.managerResetDocuments(_branch);
      await _load(_branch);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Widget _chip(String label, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: tap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: on ? brandInk : Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: on ? brandInk : mLine)),
            child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? brandYellow : brandInk)),
          ),
        ),
      );

  Widget _tf(String k, String label, {int lines = 1, int? max}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(controller: _c[k], minLines: lines, maxLines: lines == 1 ? 1 : lines + 4, maxLength: max, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: label, counterText: '', alignLabelWithHint: true)),
      );

  Widget _card(String title, List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: mCard(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 10), ...children]),
      );

  Widget _image(String label, String which, bool has, String v, String? picked, bool removed, VoidCallback pick, ValueChanged<bool> onRemove) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: mMuted)),
        const SizedBox(height: 6),
        if (has && !removed && picked == null)
          Align(alignment: Alignment.centerLeft, child: Image.network(Api.managerDocAssetUrl(which, _branch, v), headers: Api.authHeaders, height: 64, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink())),
        if (picked != null) Text('เลือกไฟล์ใหม่แล้ว: ${picked.split('/').last}', style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 6),
        OutlinedButton(onPressed: pick, child: Text(has || picked != null ? 'เปลี่ยนรูป' : 'เลือกรูป (JPG/PNG/WebP)')),
        if (has && picked == null) CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, value: removed, onChanged: (x) => onRemove(x ?? false), title: const Text('ลบรูปปัจจุบัน', style: TextStyle(fontSize: 14))),
      ]);

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return SubPage(
      title: 'เอกสาร/หัวกระดาษ',
      trailing: managerPill(),
      child: _loadError.isNotEmpty
          ? Center(child: Text(_loadError))
          : d == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                  const Text('ใช้กับหนังสือรับรองและสลิปเงินเดือนที่พนักงานเปิดในแอป', style: TextStyle(fontSize: 13, color: mMuted)),
                  const SizedBox(height: 12),
                  SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
                    _chip('แบบกลาง', _branch.isEmpty, () => _load('')),
                    for (final b in (d['branches'] as List).cast<Map>()) _chip(b['name'], _branch == b['id'], () => _load(b['id'])),
                  ])),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(_branch.isEmpty ? 'สาขาที่ไม่มีเทมเพลตเฉพาะจะใช้แบบกลางนี้' : d['hasOverride'] == true ? 'สาขานี้ใช้เทมเพลตเฉพาะสาขา' : 'สาขานี้ยังใช้เทมเพลตกลาง กดบันทึกเพื่อสร้างแบบเฉพาะสาขา', style: const TextStyle(fontSize: 12, color: mMuted)),
                  ),
                  _card('บริษัท', [
                    _tf('companyName', 'ชื่อบริษัท', max: 160),
                    _tf('companyAddress', 'ที่อยู่', lines: 3, max: 400),
                    _tf('taxId', 'เลขประจำตัวผู้เสียภาษี', max: 40),
                    _tf('phone', 'โทรศัพท์', max: 40),
                    _image('โลโก้', 'logo', d['logo']['has'] == true, d['logo']['v'], _logoPath, _removeLogo, () async { final p = await _pick(); if (p != null) setState(() { _logoPath = p; _removeLogo = false; }); }, (x) => setState(() => _removeLogo = x)),
                  ]),
                  _card('ผู้ลงนาม', [
                    _tf('signerName', 'ชื่อผู้ลงนาม', max: 120),
                    _tf('signerTitle', 'ตำแหน่ง', max: 120),
                    _image('ลายเซ็น (รูปพื้นโปร่งใสจะสวยสุด)', 'signature', d['signer']['hasImage'] == true, d['signer']['v'], _sigPath, _removeSig, () async { final p = await _pick(); if (p != null) setState(() { _sigPath = p; _removeSig = false; }); }, (x) => setState(() => _removeSig = x)),
                  ]),
                  _card('หนังสือรับรอง', [
                    _tf('certWorkTitle', 'หนังสือรับรองการทำงาน: หัวข้อ', max: 120),
                    _tf('certWorkBody', 'เนื้อหา', lines: 6, max: 4000),
                    _tf('certSalaryTitle', 'หนังสือรับรองเงินเดือน: หัวข้อ', max: 120),
                    _tf('certSalaryBody', 'เนื้อหา', lines: 6, max: 4000),
                    const Text('ตัวแปร: {name} {idCard} {company} {position} {branch} {startDate} {tenure} {since} {workedDays} {salary} {income} {incomeText} {today} · **ตัวหนา**', style: TextStyle(fontSize: 12, color: mMuted)),
                  ]),
                  _card('สลิปเงินเดือน', [
                    _tf('slipTitle', 'หัวข้อ', max: 120),
                    _tf('slipFooter', 'ข้อความท้ายสลิป', max: 300),
                    _tf('receiverLabel', 'ป้ายผู้รับเงิน', max: 60),
                    _tf('payerLabel', 'ป้ายผู้จ่ายเงิน', max: 60),
                  ]),
                  errorLine(_error),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'กำลังบันทึก…' : 'บันทึก')),
                  if (_branch.isEmpty || d['hasOverride'] == true) ...[
                    const SizedBox(height: 8),
                    TextButton(onPressed: _busy ? null : _reset, child: Text(_branch.isEmpty ? 'คืนค่าเริ่มต้น' : 'กลับไปใช้เทมเพลตกลาง', style: const TextStyle(color: Color(0xFFCD2B31)))),
                  ],
                ]),
    );
  }
}
