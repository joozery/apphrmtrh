import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'attachment_viewer.dart';
import 'manager_forms.dart';

const _status = {
  'todo': ('รอเริ่ม', Color(0xFFEEEEEE), Color(0xFF555555)),
  'doing': ('กำลังทำ', Color(0xFFE5F0FF), Color(0xFF1D5FBF)),
  'submitted': ('รอตรวจ', Color(0xFFFFF3D0), Color(0xFF9A6700)),
  'done': ('เสร็จแล้ว', Color(0xFFE4F6EC), Color(0xFF218358)),
};

class ManagerTasksScreen extends StatefulWidget {
  const ManagerTasksScreen({super.key});
  @override
  State<ManagerTasksScreen> createState() => _State();
}

class _State extends State<ManagerTasksScreen> {
  String _filter = '';
  List _rows = [];
  String _today = '';
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.managerTasks(_filter);
      if (mounted) setState(() { _rows = r['rows']; _today = r['today']; _loading = false; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  Widget _chip(String key, String label) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: () { setState(() { _filter = key; _loading = true; }); _load(); },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: _filter == key ? brandInk : Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: _filter == key ? brandInk : mLine)),
            child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _filter == key ? brandYellow : brandInk)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'งานที่มอบหมาย',
        trailing: managerPill(),
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            Row(children: [
              const Expanded(child: Text('ตรวจงานที่ส่งได้ที่แท็บอนุมัติ', style: TextStyle(fontSize: 13, color: mMuted))),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () async {
                  final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const NewTaskScreen()));
                  if (ok == true) _load();
                },
                child: const Text('+ มอบหมาย'),
              ),
            ]),
            const SizedBox(height: 12),
            SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
              _chip('', 'ทั้งหมด'),
              for (final e in _status.entries) _chip(e.key, e.value.$1),
            ])),
            const SizedBox(height: 12),
            if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
            else if (_error.isNotEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(_error)))
            else if (_rows.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('ไม่มีงาน', style: TextStyle(color: mMuted))))
            else
              for (final t in _rows)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: mCard(),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: Text(t['title'], style: const TextStyle(fontWeight: FontWeight.w700))),
                      const SizedBox(width: 8),
                      softBadge(_status[t['status']]!.$1, _status[t['status']]!.$2, _status[t['status']]!.$3),
                      InkWell(
                        onTap: () async {
                          final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
                            title: const Text('ลบงานนี้?'), content: Text(t['title'] as String),
                            actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('ลบ', style: TextStyle(color: Color(0xFFB42318))))],
                          ));
                          if (ok != true) return;
                          try { await Api.managerDeleteTask(t['id'] as String); _load(); } on ApiException catch (e) { if (context.mounted) toast(context, e.message); }
                        },
                        child: const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.delete_outline, size: 20, color: Color(0xFF8A8A84))),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Text('${t['who']} · กำหนด ${thaiShort(t['dueDate'])}${t['status'] != 'done' && (t['dueDate'] as String).compareTo(_today) < 0 ? ' · เลยกำหนด' : ''}', style: const TextStyle(fontSize: 12, color: mMuted)),
                    if ((t['description'] as String).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(t['description'], style: const TextStyle(fontSize: 13, color: mMuted))),
                    if ((t['submitNote'] ?? '') != '') Padding(padding: const EdgeInsets.only(top: 4), child: Text('พนักงานแจ้ง: ${t['submitNote']}', style: const TextStyle(fontSize: 13, color: mMuted))),
                    for (var i = 0; i < ((t['files'] as List?)?.length ?? 0); i++) attachmentButton(context, '${(t['files'] as List)[i]['name']}', kind: 'task', id: t['id'] as String, n: i),
                  ]),
                ),
          ]),
        ),
      );
}

class NewTaskScreen extends StatefulWidget {
  const NewTaskScreen({super.key});
  @override
  State<NewTaskScreen> createState() => _NewTaskState();
}

class _NewTaskState extends State<NewTaskScreen> {
  String? _emp;
  String _priority = 'normal';
  DateTime? _due;
  final _title = TextEditingController(), _desc = TextEditingController();
  bool _busy = false;
  String _error = '';

  Future<void> _submit() async {
    setState(() { _busy = true; _error = ''; });
    final r = await confirmAndSend(context, 'มอบหมายงานนี้?', 'พนักงานจะเห็นงานในแอปทันที', 'มอบหมาย',
        () => Api.managerCreateTask({'employee': _emp, 'title': _title.text.trim(), 'description': _desc.text.trim(), 'priority': _priority, 'dueDate': ymd(_due!)}));
    if (!mounted) return;
    if (r == '') { Navigator.pop(context, true); return; }
    setState(() { _busy = false; _error = r ?? ''; });
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'มอบหมายงานใหม่',
        trailing: managerPill(),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: mCard(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              StaffPicker(onChanged: (v) => setState(() => _emp = v)),
              const SizedBox(height: 10),
              TextField(controller: _title, maxLength: 120, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'ชื่องาน', counterText: '')),
              const SizedBox(height: 10),
              TextField(controller: _desc, maxLines: 3, maxLength: 1000, decoration: const InputDecoration(hintText: 'รายละเอียด', counterText: '')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _priority,
                items: const [DropdownMenuItem(value: 'low', child: Text('ความสำคัญ: ต่ำ')), DropdownMenuItem(value: 'normal', child: Text('ความสำคัญ: ปกติ')), DropdownMenuItem(value: 'high', child: Text('ความสำคัญ: สูง')), DropdownMenuItem(value: 'urgent', child: Text('ความสำคัญ: ด่วน'))],
                onChanged: (v) => setState(() => _priority = v ?? 'normal'),
              ),
              const SizedBox(height: 10),
              dateButton('กำหนดส่ง', _due, () async { final d = await pickDate(context, _due, first: DateTime.now()); if (d != null) setState(() => _due = d); }),
              errorLine(_error),
              const SizedBox(height: 14),
              FilledButton(onPressed: _busy || _emp == null || _title.text.trim().isEmpty || _due == null ? null : _submit, child: Text(_busy ? 'กำลังบันทึก…' : 'มอบหมายงาน')),
            ]),
          ),
        ]),
      );
}
