import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api.dart';
import '../core/ui.dart';

const _muted = TextStyle(fontSize: 12, color: Color(0xFF6B6B66));
const _suggestions = [
  'ใครมาสายบ่อยที่สุดเดือนนี้ 5 อันดับแรก',
  'ใครขาดงานเดือนนี้บ้าง',
  'เปรียบเทียบการมาสายเดือนนี้กับเดือนก่อน',
  'ใครใช้สิทธิ์ลาป่วยใกล้เต็มแล้ว',
  'สรุปงานที่เกินกำหนดแยกรายคน',
  'ใครมีใบเตือนหรือผลประเมินต่ำล่าสุด',
];

/// Chat with the AI about employee data (dashboard "ถาม AI"). Each question counts as one AI call of the monthly limit.
class ManagerAiChatScreen extends StatefulWidget {
  const ManagerAiChatScreen({super.key});
  @override
  State<ManagerAiChatScreen> createState() => _ChatState();
}

class _ChatState extends State<ManagerAiChatScreen> {
  final _turns = <Map<String, String>>[];
  final _text = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;
  String _error = '';
  String _chatId = '';

  @override
  void initState() { super.initState(); _openHistory(auto: true); }

  Future<void> _openHistory({bool auto = false}) async {
    try {
      final chats = await Api.managerAiChats();
      if (!mounted || chats.isEmpty) { if (!auto && mounted) toast(context, 'ยังไม่มีประวัติการสนทนา'); return; }
      if (auto) return;
      final pick = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (c) => StatefulBuilder(builder: (c, setS) => SafeArea(child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('การสนทนาก่อนหน้า (เก็บ 30 วัน)', style: TextStyle(fontWeight: FontWeight.w700))),
          for (final x in chats)
            ListTile(
              title: Text('${x['title']}', maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${x['updatedAt']}'.substring(0, 10), style: _muted),
              trailing: IconButton(icon: const Icon(LucideIcons.trash2, size: 18), onPressed: () async { await Api.managerAiChatDelete('${x['id']}'); chats.remove(x); setS(() {}); if (_chatId == '${x['id']}') _newChat(); }),
              onTap: () => Navigator.pop(c, '${x['id']}'),
            ),
        ]))),
      );
      if (pick == null) return;
      final msgs = await Api.managerAiChatMessages(pick);
      if (mounted) setState(() { _chatId = pick; _error = ''; _turns..clear()..addAll([for (final m in msgs) {'role': '${m['role']}', 'content': '${m['content']}'}]); });
      _toEnd();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  void _newChat() => setState(() { _chatId = ''; _turns.clear(); _error = ''; });

  @override
  void dispose() { _text.dispose(); _scroll.dispose(); super.dispose(); }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  Future<void> _send(String q) async {
    final question = q.trim();
    if (question.isEmpty || _busy) return;
    setState(() { _turns.add({'role': 'user', 'content': question}); _busy = true; _error = ''; _text.clear(); });
    _toEnd();
    try {
      final r = await Api.managerAiChat(_chatId, question);
      if (mounted) setState(() { _chatId = '${r['chatId']}'; _turns.add({'role': 'assistant', 'content': '${r['answer']}'}); });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
      _toEnd();
    }
  }

  Widget _bubble(Map<String, String> t) {
    final me = t['role'] == 'user';
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.86),
        decoration: BoxDecoration(color: me ? const Color(0xFFFFF7CC) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFECECE8))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!me) const Padding(padding: EdgeInsets.only(bottom: 4), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(LucideIcons.sparkles, size: 12, color: Color(0xFF6B6B66)), SizedBox(width: 4), Text('AI', style: _muted)])),
          SelectableText(t['content']!, style: const TextStyle(fontSize: 14, height: 1.55)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'ถามข้อมูลด้วย AI',
        trailing: managerPill(),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : _openHistory, icon: const Icon(LucideIcons.history, size: 16), label: const Text('ประวัติการถาม'))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : _newChat, icon: const Icon(LucideIcons.messageSquarePlus, size: 16), label: const Text('แชทใหม่'))),
            ]),
          ),
          Expanded(
            child: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), children: [
              if (_turns.isEmpty) ...[
                const Text('ถามเป็นภาษาไทยได้เลย เช่น', style: _muted),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final s in _suggestions) ActionChip(label: Text(s, style: const TextStyle(fontSize: 12.5)), onPressed: _busy ? null : () => _send(s))]),
                const SizedBox(height: 12),
                const Text('AI เห็นเฉพาะข้อมูลสรุปที่อ้างด้วยรหัสพนักงาน (ไม่ส่งชื่อ เลขบัตร บัญชีธนาคาร เบอร์โทร) ทุกคำถามนับเป็น 1 ครั้งของโควตา AI รายเดือน', style: _muted),
              ],
              for (final t in _turns) _bubble(t),
              if (_busy) const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('AI กำลังวิเคราะห์ข้อมูล…', style: _muted)),
              if (_error.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(_error, style: const TextStyle(color: Color(0xFFB42318), fontSize: 13))),
            ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Expanded(child: TextField(controller: _text, enabled: !_busy, maxLength: 500, minLines: 1, maxLines: 3, textInputAction: TextInputAction.send, onSubmitted: _send, decoration: const InputDecoration(hintText: 'พิมพ์คำถามเกี่ยวกับพนักงาน การลงเวลา การลา งาน…', counterText: ''))),
                  const SizedBox(width: 8),
                  IconButton.filled(onPressed: _busy ? null : () => _send(_text.text), icon: const Icon(LucideIcons.send, size: 18)),
                ]),
                const Padding(padding: EdgeInsets.only(top: 4), child: Text('คำตอบเป็นข้อเสนอแนะประกอบการตัดสินใจ โปรดตรวจสอบกับข้อมูลจริง', style: _muted)),
              ]),
            ),
          ),
        ]),
      );
}
