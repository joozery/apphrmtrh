import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';

const _taskStatus = {
  'todo': ('รอดำเนินการ', Color(0xFFEEEEEE), Color(0xFF555555)),
  'doing': ('กำลังทำ', Color(0xFFE3EEFB), Color(0xFF2E60A0)),
  'submitted': ('รอตรวจ', Color(0xFFFFF3D0), Color(0xFF9A6700)),
  'done': ('เสร็จแล้ว', Color(0xFFE4F6EC), Color(0xFF218358)),
};
const _priority = {'high': 'ด่วน', 'normal': 'ปกติ', 'low': 'ไม่เร่งด่วน'};

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  Map<String, dynamic>? _d;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final d = await Api.tasks();
      if (mounted) setState(() { _d = d; _error = null; });
      refreshUnread();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _move(Map t, String status) async {
    String note = '';
    final photos = <String>[];
    if (status == 'submitted') {
      final c = TextEditingController();
      Future<void> addPhoto(StateSetter setS) async {
        final src = await showModalBottomSheet<ImageSource>(
          context: context,
          builder: (x) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('ถ่ายรูป'), onTap: () => Navigator.pop(x, ImageSource.camera)),
            ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('เลือกรูปจากเครื่อง'), onTap: () => Navigator.pop(x, ImageSource.gallery)),
          ])),
        );
        if (src == null) return;
        // Scaled down (long side 2000px, JPEG) to stay under the server's 4 MB limit.
        final picked = await ImagePicker().pickImage(source: src, maxWidth: 2000, maxHeight: 2000, imageQuality: 85);
        if (picked != null) setS(() => photos.add(picked.path));
      }
      final go = await openSheet(context, StatefulBuilder(builder: (ctx, setS) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('ส่งงานให้ตรวจ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        TextField(controller: c, maxLength: 300, maxLines: 3, decoration: const InputDecoration(labelText: 'หมายเหตุ (ถ้ามี)')),
        const SizedBox(height: 4),
        const Text('รูปผลงาน (ไม่เกิน 3 รูป)', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: photos.length >= 3 ? null : () => addPhoto(setS),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.add_a_photo_outlined, size: 20),
          label: Text(photos.isEmpty ? 'อัปโหลดรูปผลงาน' : 'เพิ่มรูป (${photos.length}/3)'),
        ),
        if (photos.isNotEmpty) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in photos) Stack(clipBehavior: Clip.none, children: [
              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(p), width: 84, height: 84, fit: BoxFit.cover)),
              Positioned(right: -6, top: -6, child: InkWell(
                onTap: () => setS(() => photos.remove(p)),
                child: const CircleAvatar(radius: 12, backgroundColor: Colors.black87, child: Icon(Icons.close, size: 14, color: Colors.white)),
              )),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ส่งงาน')),
      ])));
      if (go != true) return;
      note = c.text;
    }
    try {
      if (status == 'submitted') {
        await Api.submitTask(t['id'] as String, note, photos);
      } else {
        await Api.setTaskStatus(t['id'] as String, status, note);
      }
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _report() async {
    final c = TextEditingController();
    final go = await openSheet(context, Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('รายงานประจำวัน', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      const Text('บันทึกซ้ำในวันเดียวกันจะแทนที่รายงานเดิม', style: TextStyle(fontSize: 12, color: mutedText)),
      const SizedBox(height: 12),
      TextField(controller: c, maxLength: 1500, maxLines: 6, decoration: const InputDecoration(labelText: 'สรุปงานของวันนี้')),
      const SizedBox(height: 8),
      Builder(builder: (ctx) => FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('บันทึกรายงาน'))),
    ]));
    if (go != true) return;
    try {
      await Api.saveReport(c.text);
      if (mounted) toast(context, 'บันทึกรายงานแล้ว');
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_error != null) {
      body = Center(child: Text(_error!));
    } else if (_d == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final tasks = (_d!['tasks'] as List).cast<Map>();
      final reports = (_d!['reports'] as List).cast<Map>();
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
          if (tasks.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('ยังไม่มีงานที่ได้รับมอบหมาย', style: TextStyle(color: mutedText)))),
          for (final t in tasks) _card(t),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('รายงานประจำวัน', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 44)), onPressed: _report, child: const Text('เขียนรายงานวันนี้')),
          ]),
          const SizedBox(height: 8),
          if (reports.isEmpty) const Text('ยังไม่มีรายงาน', style: TextStyle(color: mutedText)),
          for (final r in reports)
            Container(
              margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: lineColor)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(thaiDate(r['date'] as String), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 4),
                Text(r['text'] as String, style: const TextStyle(fontSize: 14)),
              ]),
            ),
        ]),
      );
    }
    return SubPage(title: 'งานของฉัน', child: body);
  }

  Widget _card(Map t) {
    final st = _taskStatus[t['status']] ?? _taskStatus['todo']!;
    final overdue = t['overdue'] == true;
    final status = t['status'] as String;
    return Container(
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: lineColor)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(t['title'] as String, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
          softBadge(st.$1, st.$2, st.$3),
        ]),
        if ((t['description'] ?? '').toString().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(t['description'] as String, style: const TextStyle(fontSize: 13, color: mutedText)),
        ],
        const SizedBox(height: 8),
        Row(children: [
          Text('กำหนดส่ง ${thaiDate(t['dueDate'] as String)}', style: TextStyle(fontSize: 12, color: overdue ? const Color(0xFFCD2B31) : mutedText, fontWeight: overdue ? FontWeight.w700 : FontWeight.w400)),
          const Spacer(),
          Text(_priority[t['priority']] ?? '', style: const TextStyle(fontSize: 12, color: mutedText)),
        ]),
        if ((t['reviewNote'] ?? '').toString().isNotEmpty) ...[
          const SizedBox(height: 8),
          InfoCallout('หมายเหตุจาก HR: ${t['reviewNote']}'),
        ],
        if (status == 'todo' || status == 'doing') ...[
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: () => _move(t, status == 'todo' ? 'doing' : 'submitted'),
            child: Text(status == 'todo' ? 'เริ่มทำงาน' : 'ส่งงาน'),
          )),
        ],
      ]),
    );
  }
}
