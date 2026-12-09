import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';
import '../core/widgets.dart';

const _line = Color(0xFFECECE8);
const _muted = Color(0xFF6B6B66);

Future<bool> confirmDialog(BuildContext context, String title, String desc, String label, {bool danger = false}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(desc),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: const Color(0xFFCD2B31), foregroundColor: Colors.white) : null,
            onPressed: () => Navigator.pop(c, true),
            child: Text(label),
          ),
        ],
      ),
    ) ??
    false;

class ManagerAnnouncementsScreen extends StatefulWidget {
  const ManagerAnnouncementsScreen({super.key});
  @override
  State<ManagerAnnouncementsScreen> createState() => _State();
}

class _State extends State<ManagerAnnouncementsScreen> {
  final _title = TextEditingController(), _body = TextEditingController();
  List _rows = [];
  bool _loading = true, _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.managerAnnouncements();
      if (mounted) setState(() { _rows = r; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _post() async {
    if (!await confirmDialog(context, 'ประกาศข่าวสารถึงพนักงานทุกคน?', 'ข่าวจะแสดงที่หน้าหลักของแอปพนักงานทันที', 'ประกาศ')) return;
    setState(() { _busy = true; _error = ''; });
    try {
      await Api.managerPostAnnouncement(_title.text.trim(), _body.text.trim());
      _title.clear();
      _body.clear();
      await _load();
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _remove(Map a) async {
    if (!await confirmDialog(context, 'ลบข่าว "${a['title']}"?', 'พนักงานจะไม่เห็นข่าวนี้อีก', 'ลบ', danger: true)) return;
    try {
      await Api.managerDeleteAnnouncement(a['id']);
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'ข่าวสาร',
        trailing: managerPill(),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          const Text('ประกาศถึงพนักงานทุกคน แสดงที่หน้าหลักของแอป', style: TextStyle(fontSize: 13, color: _muted)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('ประกาศใหม่', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              TextField(controller: _title, maxLength: 100, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'หัวข้อ', counterText: '')),
              const SizedBox(height: 10),
              TextField(controller: _body, maxLines: 4, maxLength: 2000, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'รายละเอียด', counterText: '')),
              if (_error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error, style: const TextStyle(color: Color(0xFFCD2B31), fontSize: 13))),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy || _title.text.trim().isEmpty || _body.text.trim().isEmpty ? null : _post,
                child: Text(_busy ? 'กำลังบันทึก…' : 'ประกาศ'),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
          else if (_rows.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('ยังไม่มีข่าว', style: TextStyle(color: _muted))))
          else
            for (final a in _rows)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text(a['title'], style: const TextStyle(fontWeight: FontWeight.w700))),
                    GestureDetector(onTap: () => _remove(a), child: const Padding(padding: EdgeInsets.only(left: 8), child: Text('ลบ', style: TextStyle(color: Color(0xFFCD2B31), fontWeight: FontWeight.w600)))),
                  ]),
                  const SizedBox(height: 4),
                  Text(a['body'], style: const TextStyle(fontSize: 13, color: _muted)),
                  const SizedBox(height: 4),
                  Text(thaiShort(a['at']), style: const TextStyle(fontSize: 12, color: _muted)),
                ]),
              ),
        ]),
      );
}
