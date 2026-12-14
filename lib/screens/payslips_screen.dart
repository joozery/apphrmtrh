import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'doc_viewer.dart';

const _certLabel = {'work': 'หนังสือรับรองการทำงาน', 'salary': 'หนังสือรับรองเงินเดือน'};

/// "เอกสาร" tab with two sub-tabs: payslips (and back-dated slip requests) and certificates (requests).
class PayslipsScreen extends StatefulWidget {
  const PayslipsScreen({super.key});
  @override
  State<PayslipsScreen> createState() => _PayslipsScreenState();
}

class _PayslipsScreenState extends State<PayslipsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List? _slips;
  List<Map> _reqs = [];
  String? _error;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final r = await Future.wait([Api.payslips(), Api.requests()]);
      if (!mounted) return;
      setState(() {
        _slips = r[0];
        _reqs = r[1].cast<Map>().where((e) => e['kind'] == 'slip' || e['kind'] == 'certificate').toList();
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _open(String title, String path) => Navigator.push(context, MaterialPageRoute(builder: (_) => DocViewer(title: title, path: path)));

  Future<void> _sheet(Widget form) async {
    if (await openSheet(context, form) == true) _load();
  }

  List<String> get _requestable {
    final open = (_slips ?? []).map((s) => s['month'] as String).toSet();
    final now = DateTime.now();
    return [
      for (var i = 1; i <= 12; i++)
        () { final d = DateTime(now.year, now.month - i); return '${d.year}-${d.month.toString().padLeft(2, '0')}'; }(),
    ].where((m) => !open.contains(m)).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return Center(child: Text(_error!));
    if (_slips == null) return const Center(child: CircularProgressIndicator());
    final months = _slips!.map((s) => s['month'] as String).toSet();
    final slipReqs = _reqs.where((r) => r['kind'] == 'slip').toList();
    final certReqs = _reqs.where((r) => r['kind'] == 'certificate').toList();
    Widget page(List<Widget> children) => RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: children));
    Widget heading(String s) => Padding(padding: const EdgeInsets.only(top: 8, bottom: 8), child: Text(s, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)));
    return Column(children: [
      const Align(alignment: Alignment.centerLeft, child: PageTitle('เอกสารของฉัน')),
      TabBar(controller: _tabs, tabs: const [Tab(text: 'สลิปเงินเดือน'), Tab(text: 'หนังสือรับรอง')]),
      Expanded(
        child: TabBarView(controller: _tabs, children: [
          page([
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEDEDE8), foregroundColor: brandInk, minimumSize: const Size(0, 46)),
              onPressed: () => _sheet(_SlipForm(months: _requestable)),
              icon: const Icon(LucideIcons.history, size: 16), label: const Text('ขอสลิปย้อนหลัง'),
            ),
            if (slipReqs.isNotEmpty) ...[heading('คำขอสลิป'), for (final r in slipReqs) _reqCard(r, months)],
            heading('สลิปที่เปิดได้'),
            if (_slips!.isEmpty) _box(const Text('ยังไม่มีสลิป สลิปจะแสดงเมื่อฝ่ายบุคคลปิดรอบเงินเดือน', style: TextStyle(fontSize: 13, color: mutedText))),
            for (final s in _slips!.cast<Map>())
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _open('สลิป ${thaiMonth(s['month'] as String)}', '/print/slip/${s['month']}'),
                child: _box(Row(children: [
                  const Icon(LucideIcons.fileText, size: 18, color: Color(0xFF9A6700)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(thaiMonth(s['month'] as String), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                  Text(baht(s['net'] as num), style: const TextStyle(fontSize: 13, color: mutedText)),
                  const SizedBox(width: 6),
                  const Icon(LucideIcons.chevronRight, size: 18, color: Color(0xFF9A9A94)),
                ])),
              ),
          ]),
          page([
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFF3B0), foregroundColor: brandInk, minimumSize: const Size(0, 46)),
              onPressed: () => _sheet(const _CertForm()),
              icon: const Icon(LucideIcons.award, size: 16), label: const Text('ขอหนังสือรับรอง'),
            ),
            heading('คำขอหนังสือรับรอง'),
            if (certReqs.isEmpty) _box(const Text('ยังไม่มีคำขอ กดปุ่มด้านบนเพื่อขอ HR จะพิจารณาและแจ้งผลในแอป', style: TextStyle(fontSize: 13, color: mutedText))),
            for (final r in certReqs) _reqCard(r, months),
          ]),
        ]),
      ),
    ]);
  }

  Widget _box(Widget child) => Container(
        width: double.infinity, margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: lineColor)),
        child: child,
      );

  Widget _reqCard(Map r, Set<String> months) {
    final isSlip = r['kind'] == 'slip';
    final title = isSlip ? 'สลิป ${thaiMonth(r['month'] as String)}' : (_certLabel[r['certKind']] ?? 'หนังสือรับรอง');
    final path = isSlip ? '/print/slip/${r['month']}' : '/print/certificate/${r['certKind']}';
    final approved = r['status'] == 'approved';
    final waiting = approved && isSlip && !months.contains(r['month']);
    final created = (r['createdAt'] as String).substring(0, 10);
    return _box(Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        Text('ขอเมื่อ ${thaiDate(created)}${!isSlip && (r['purpose'] ?? '').toString().isNotEmpty ? ' · ${r['purpose']}' : ''}', style: const TextStyle(fontSize: 12, color: mutedText)),
        if ((r['decisionNote'] ?? '').toString().isNotEmpty) Text('หมายเหตุ: ${r['decisionNote']}', style: const TextStyle(fontSize: 12, color: mutedText)),
      ])),
      const SizedBox(width: 8),
      if (waiting) const Text('อนุมัติแล้ว\nรอปิดงวดเงินเดือน', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, color: mutedText))
      else if (approved) FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 16)), onPressed: () => _open(title, path), child: const Text('เปิด'))
      else statusChip(r['status'] as String),
    ]));
  }
}

class _CertForm extends StatefulWidget {
  const _CertForm();
  @override
  State<_CertForm> createState() => _CertFormState();
}

class _CertFormState extends State<_CertForm> {
  String _kind = 'work';
  final _purpose = TextEditingController();
  String? _error;
  bool _busy = false;

  Future<void> _send() async {
    setState(() { _busy = true; _error = null; });
    try {
      await Api.submitRequest({'kind': 'certificate', 'certKind': _kind, 'purpose': _purpose.text});
      if (mounted) { Navigator.pop(context, true); toast(context, 'ส่งคำขอแล้ว'); }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Padding(padding: EdgeInsets.only(bottom: 14), child: Text('ขอหนังสือรับรอง', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        DropdownButtonFormField<String>(
          initialValue: _kind,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'work', child: Text('หนังสือรับรองการทำงาน')),
            DropdownMenuItem(value: 'salary', child: Text('หนังสือรับรองเงินเดือน')),
          ],
          onChanged: (v) => setState(() => _kind = v ?? 'work'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _purpose, decoration: const InputDecoration(hintText: 'นำไปใช้เพื่อ เช่น ยื่นกู้ธนาคาร')),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Color(0xFFCD2B31), fontSize: 13))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _send, child: Text(_busy ? 'กำลังส่ง…' : 'ส่งคำขอ')),
      ]);
}

class _SlipForm extends StatefulWidget {
  const _SlipForm({required this.months});
  final List<String> months;
  @override
  State<_SlipForm> createState() => _SlipFormState();
}

class _SlipFormState extends State<_SlipForm> {
  late String? _month = widget.months.isEmpty ? null : widget.months.first;
  String? _error;
  bool _busy = false;

  Future<void> _send() async {
    setState(() { _busy = true; _error = null; });
    try {
      await Api.submitRequest({'kind': 'slip', 'month': _month});
      if (mounted) { Navigator.pop(context, true); toast(context, 'ส่งคำขอแล้ว'); }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('ขอสลิปย้อนหลัง', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('สลิป 6 เดือนล่าสุดเปิดได้ทันที เดือนที่เก่ากว่านั้นต้องรอแอดมินอนุมัติ', style: TextStyle(fontSize: 13, color: mutedText)),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _month,
          isExpanded: true,
          items: [for (final m in widget.months) DropdownMenuItem(value: m, child: Text(thaiMonth(m)))],
          onChanged: (v) => setState(() => _month = v),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Color(0xFFCD2B31), fontSize: 13))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy || _month == null ? null : _send, child: Text(_busy ? 'กำลังส่ง…' : 'ส่งคำขอ')),
      ]);
}
