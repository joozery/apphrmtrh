import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/ui.dart';

const leaveTypes = {'annual': 'ลาพักร้อน', 'sick': 'ลาป่วย', 'personal': 'ลากิจ', 'other': 'ลาอื่นๆ'};
const kindLabels = {'advance': 'เบิกเงินล่วงหน้า', 'certificate': 'ขอหนังสือรับรอง', 'slip': 'ขอสลิปย้อนหลัง', 'punch': 'แก้ไขเวลาลงเวลา'};

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});
  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  Map<String, dynamic>? _leaves;
  List? _requests;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final r = await Future.wait([Api.leaves(), Api.requests()]);
      if (mounted) setState(() { _leaves = r[0] as Map<String, dynamic>; _requests = r[1] as List; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _sheet(Widget form) async {
    final done = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, showDragHandle: true,
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: form),
      ),
    );
    if (done == true) { _load(); if (mounted) toast(context, 'ส่งคำขอแล้ว'); }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(title: const Text('คำขอ'), centerTitle: true, bottom: const TabBar(tabs: [Tab(text: 'การลา'), Tab(text: 'คำขออื่นๆ')])),
          body: _error != null
              ? Center(child: Text(_error!))
              : _leaves == null
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(children: [_leaveTab(), _requestTab()]),
        ),
      );

  Widget _leaveTab() {
    final quota = (_leaves!['quota'] as List).cast<Map>();
    final leaves = (_leaves!['leaves'] as List).cast<Map>();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        FilledButton.icon(onPressed: () => _sheet(const _LeaveForm()), icon: const Icon(Icons.add), label: const Text('ขอลา')),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final q in quota) SizedBox(
            width: (MediaQuery.of(context).size.width - 40) / 2,
            child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(leaveTypes[q['type']] ?? '${q['type']}', style: const TextStyle(color: Colors.black54)),
              Text(q['quota'] == 0 ? 'ใช้แล้ว ${q['used']} วัน' : '${q['used']} / ${q['quota']} วัน', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ]))),
          ),
        ]),
        const SizedBox(height: 16),
        for (final l in leaves) Padding(padding: const EdgeInsets.only(bottom: 8), child: Card(child: ListTile(
          title: Text('${leaveTypes[l['type']]} · ${l['days']} วัน'),
          subtitle: Text('${l['startDate']} – ${l['endDate']}\n${l['reason']}'),
          isThreeLine: true,
          trailing: statusChip('${l['status']}'),
        ))),
        if (leaves.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('ยังไม่มีใบลา'))),
      ]),
    );
  }

  Widget _requestTab() {
    final reqs = _requests!.cast<Map>();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        FilledButton.icon(onPressed: () => _sheet(const _RequestForm()), icon: const Icon(Icons.add), label: const Text('สร้างคำขอ')),
        const SizedBox(height: 12),
        for (final r in reqs) Padding(padding: const EdgeInsets.only(bottom: 8), child: Card(child: ListTile(
          title: Text(kindLabels[r['kind']] ?? '${r['kind']}'),
          subtitle: Text([
            if (r['amount'] != null) baht(r['amount']),
            if (r['month'] != null) '${r['month']}',
            if (r['fixDate'] != null) '${r['fixDate']}',
            if (r['purpose'] != null) '${r['purpose']}',
            if (r['note'] != null && '${r['note']}'.isNotEmpty) '${r['note']}',
          ].join(' · ')),
          trailing: statusChip('${r['status']}'),
        ))),
        if (reqs.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('ยังไม่มีคำขอ'))),
      ]),
    );
  }
}

class _LeaveForm extends StatefulWidget {
  const _LeaveForm();
  @override
  State<_LeaveForm> createState() => _LeaveFormState();
}

class _LeaveFormState extends State<_LeaveForm> {
  String _type = 'annual';
  DateTime _start = DateTime.now();
  DateTime _end = DateTime.now();
  final _reason = TextEditingController();
  bool _busy = false;
  String? _error;
  final _f = DateFormat('yyyy-MM-dd');

  Future<void> _pick(bool start) async {
    final d = await showDatePicker(context: context, initialDate: start ? _start : _end, firstDate: DateTime.now().subtract(const Duration(days: 7)), lastDate: DateTime.now().add(const Duration(days: 366)));
    if (d == null) return;
    setState(() { if (start) { _start = d; if (_end.isBefore(d)) _end = d; } else { _end = d; } });
  }

  Future<void> _send() async {
    setState(() { _busy = true; _error = null; });
    try {
      await Api.submitLeave({'type': _type, 'startDate': _f.format(_start), 'endDate': _f.format(_end), 'reason': _reason.text});
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('ขอลา', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _type,
          decoration: const InputDecoration(labelText: 'ประเภทการลา'),
          items: [for (final e in leaveTypes.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() => _type = v ?? 'annual'),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => _pick(true), child: Text('เริ่ม ${_f.format(_start)}'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(onPressed: () => _pick(false), child: Text('ถึง ${_f.format(_end)}'))),
        ]),
        const SizedBox(height: 12),
        TextField(controller: _reason, maxLines: 2, decoration: const InputDecoration(labelText: 'เหตุผล')),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _send, child: const Text('ส่งใบลา')),
      ]);
}

class _RequestForm extends StatefulWidget {
  const _RequestForm();
  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<_RequestForm> {
  String _kind = 'advance';
  String _cert = 'work';
  final _amount = TextEditingController();
  final _text = TextEditingController();
  final _month = TextEditingController();
  final _date = TextEditingController();
  final _in = TextEditingController();
  final _out = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _send() async {
    final body = <String, dynamic>{'kind': _kind};
    switch (_kind) {
      case 'advance': body.addAll({'amount': int.tryParse(_amount.text) ?? 0, 'note': _text.text});
      case 'certificate': body.addAll({'certKind': _cert, 'purpose': _text.text});
      case 'slip': body['month'] = _month.text.trim();
      case 'punch': body.addAll({'date': _date.text.trim(), 'checkIn': _in.text.trim(), 'checkOut': _out.text.trim(), 'reason': _text.text});
    }
    setState(() { _busy = true; _error = null; });
    try {
      await Api.submitRequest(body);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, {TextInputType? type}) =>
      Padding(padding: const EdgeInsets.only(top: 12), child: TextField(controller: c, keyboardType: type, decoration: InputDecoration(labelText: label)));

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('สร้างคำขอ', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _kind,
          decoration: const InputDecoration(labelText: 'ประเภทคำขอ'),
          items: [for (final e in kindLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() => _kind = v ?? 'advance'),
        ),
        if (_kind == 'advance') _field(_amount, 'จำนวนเงิน (บาท)', type: TextInputType.number),
        if (_kind == 'certificate') Padding(padding: const EdgeInsets.only(top: 12), child: SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'work', label: Text('รับรองการทำงาน')), ButtonSegment(value: 'salary', label: Text('รับรองเงินเดือน'))],
          selected: {_cert}, onSelectionChanged: (s) => setState(() => _cert = s.first),
        )),
        if (_kind == 'slip') _field(_month, 'เดือน (เช่น 2026-10)'),
        if (_kind == 'punch') ...[_field(_date, 'วันที่ (YYYY-MM-DD)'), _field(_in, 'เวลาเข้า (HH:MM)'), _field(_out, 'เวลาออก (HH:MM)')],
        if (_kind != 'slip') _field(_text, _kind == 'certificate' ? 'วัตถุประสงค์' : _kind == 'punch' ? 'เหตุผล' : 'หมายเหตุ'),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _send, child: const Text('ส่งคำขอ')),
      ]);
}
