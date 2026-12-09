import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';
import 'manager_forms.dart';

/// Branches and commission rate (web /m/settings/branches).
class ManagerBranchesScreen extends StatefulWidget {
  const ManagerBranchesScreen({super.key});
  @override
  State<ManagerBranchesScreen> createState() => _State();
}

class _State extends State<ManagerBranchesScreen> {
  List? _rows;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.managerBranches();
      if (mounted) setState(() => _rows = r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _edit([Map? b]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => _BranchForm(b: b)));
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'สาขา',
        trailing: managerPill(),
        child: _error.isNotEmpty
            ? Center(child: Text(_error))
            : _rows == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                    Align(alignment: Alignment.centerRight, child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), onPressed: _edit, child: const Text('+ เพิ่มสาขา'))),
                    const SizedBox(height: 12),
                    for (final b in _rows!.cast<Map>())
                      GestureDetector(
                        onTap: () => _edit(b),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: mCard(),
                          child: Row(children: [
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(b['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${b['staff']} คน · ค่าคอม ${b['commissionPercent']}%', style: const TextStyle(fontSize: 12, color: mMuted)),
                            ])),
                            const Icon(Icons.chevron_right, color: mMuted),
                          ]),
                        ),
                      ),
                  ]),
      );
}

class _BranchForm extends StatefulWidget {
  const _BranchForm({this.b});
  final Map? b;
  @override
  State<_BranchForm> createState() => _BranchFormState();
}

class _BranchFormState extends State<_BranchForm> {
  late final _name = TextEditingController(text: widget.b?['name'] ?? '');
  late final _pct = TextEditingController(text: '${widget.b?['commissionPercent'] ?? 2}');
  bool _busy = false;
  String _error = '';

  Future<void> _save() async {
    setState(() { _busy = true; _error = ''; });
    final edit = widget.b != null;
    final r = await confirmAndSend(
      context,
      edit ? 'บันทึกการแก้ไขสาขา "${widget.b!['name']}"?' : 'เพิ่มสาขาใหม่?',
      edit ? 'อัตราค่าคอมใหม่ใช้กับเงินเดือนที่ยังไม่ปิดงวด' : 'สาขาใหม่จะเลือกได้ในฟอร์มพนักงานทันที',
      'บันทึก',
      () => Api.managerSaveBranch({'id': widget.b?['id'] ?? '', 'name': _name.text.trim(), 'commissionPercent': _pct.text.trim()}),
    );
    if (!mounted) return;
    if (r == '') { Navigator.pop(context, true); return; }
    setState(() { _busy = false; _error = r ?? ''; });
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: widget.b == null ? 'เพิ่มสาขา' : 'แก้ไขสาขา',
        trailing: managerPill(),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: mCard(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(controller: _name, maxLength: 60, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ชื่อสาขา', counterText: '')),
              const SizedBox(height: 10),
              TextField(controller: _pct, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ค่าคอมมิชชัน (% ของยอดขาย)')),
              errorLine(_error),
              const SizedBox(height: 12),
              FilledButton(onPressed: _busy || _name.text.trim().isEmpty ? null : _save, child: Text(_busy ? 'กำลังบันทึก…' : 'บันทึก')),
            ]),
          ),
        ]),
      );
}
