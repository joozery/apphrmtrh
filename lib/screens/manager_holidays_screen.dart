import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'manager_announcements_screen.dart' show confirmDialog;

const _line = Color(0xFFECECE8);
const _muted = Color(0xFF6B6B66);

class ManagerHolidaysScreen extends StatefulWidget {
  const ManagerHolidaysScreen({super.key});
  @override
  State<ManagerHolidaysScreen> createState() => _State();
}

class _State extends State<ManagerHolidaysScreen> {
  final _name = TextEditingController();
  DateTime? _date;
  List _rows = [];
  String _today = '';
  bool _loading = true, _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.managerHolidays();
      if (mounted) setState(() { _rows = r['rows']; _today = r['today']; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _pick() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: _date ?? now, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 2, 12, 31));
    if (d != null) setState(() => _date = d);
  }

  Future<void> _add() async {
    if (!await confirmDialog(context, 'เพิ่มวันหยุดบริษัท?', 'ไม่นับเป็นวันขาดงานของพนักงานทุกคน', 'เพิ่มวันหยุด')) return;
    setState(() { _busy = true; _error = ''; });
    try {
      await Api.managerSaveHoliday(DateFormat('yyyy-MM-dd').format(_date!), _name.text.trim());
      _name.clear();
      _date = null;
      await _load();
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _remove(Map h) async {
    if (!await confirmDialog(context, 'ลบวันหยุด "${h['name']}"?', 'ปฏิทินของพนักงานจะเปลี่ยนตาม', 'ลบ', danger: true)) return;
    try {
      await Api.managerDeleteHoliday(h['date']);
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'วันหยุดบริษัท',
        trailing: managerPill(),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          const Text('เพิ่ม/ลบแล้วปฏิทินของพนักงานทุกคนเปลี่ยนตามทันที', style: TextStyle(fontSize: 13, color: _muted)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('เพิ่มวันหยุด', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: _pick, child: Text(_date == null ? 'เลือกวันที่' : thaiShort(DateFormat('yyyy-MM-dd').format(_date!)))),
              const SizedBox(height: 10),
              TextField(controller: _name, maxLength: 80, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'ชื่อวันหยุด', counterText: '')),
              if (_error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error, style: const TextStyle(color: Color(0xFFCD2B31), fontSize: 13))),
              const SizedBox(height: 12),
              FilledButton(onPressed: _busy || _date == null || _name.text.trim().isEmpty ? null : _add, child: Text(_busy ? 'กำลังบันทึก…' : 'เพิ่มวันหยุด')),
            ]),
          ),
          const SizedBox(height: 12),
          if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
          else if (_rows.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('ยังไม่มีวันหยุด', style: TextStyle(color: _muted))))
          else
            for (final h in _rows)
              Opacity(
                opacity: (h['date'] as String).compareTo(_today) < 0 ? 0.55 : 1,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(thaiShort(h['date']), style: const TextStyle(fontSize: 12, color: _muted)),
                    ])),
                    GestureDetector(onTap: () => _remove(h), child: const Text('ลบ', style: TextStyle(color: Color(0xFFCD2B31), fontWeight: FontWeight.w600))),
                  ]),
                ),
              ),
        ]),
      );
}
