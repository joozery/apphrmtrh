import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/api.dart';
import '../core/ui.dart';
import 'manager_forms.dart';

const _thMonths = ['มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน', 'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'];
String _thMonth(String ym) { final p = ym.split('-'); return '${_thMonths[int.parse(p[1]) - 1]} ${int.parse(p[0]) + 543}'; }
String _shift(String ym, int by) { final p = ym.split('-'); final d = DateTime(int.parse(p[0]), int.parse(p[1]) + by, 1); return '${d.year}-${d.month.toString().padLeft(2, '0')}'; }

/// Monthly Excel reports (web /m/reports). The file is downloaded then handed to the share sheet (save to Files, LINE, mail…).
class ManagerReportsScreen extends StatefulWidget {
  const ManagerReportsScreen({super.key});
  @override
  State<ManagerReportsScreen> createState() => _State();
}

class _State extends State<ManagerReportsScreen> {
  late final String _cur;
  late String _month;
  String? _busy;
  bool _seesPay = true;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _cur = _month = '${n.year}-${n.month.toString().padLeft(2, '0')}';
    // HR may have pay hidden by an executive: the payroll sheet is only offered when the payroll API allows it.
    Api.managerPayroll(_cur).then((_) {}, onError: (_) { if (mounted) setState(() => _seesPay = false); });
  }

  Future<void> _get(String type) async {
    setState(() => _busy = type);
    try {
      final dir = (await getTemporaryDirectory()).path;
      final path = await Api.managerReport(_month, type, dir);
      if (!mounted) return;
      await SharePlus.instance.share(ShareParams(files: [XFile(path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')], subject: 'รายงาน THR $_month'));
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) toast(context, 'เปิดไฟล์ไม่สำเร็จ');
    }
    if (mounted) setState(() => _busy = null);
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      ('attendance', 'สรุปการลงเวลา', 'วันทำงาน สาย ขาด ลา รายคน', Icons.event_available),
      ('daily', 'ลงเวลารายวัน', 'เวลาเข้า-ออกทุกวัน', Icons.schedule),
      ('leave', 'ใบลา', 'ใบลาที่คาบเกี่ยวเดือนนี้', Icons.event_busy),
      ('requests', 'คำขอ', 'เบิกเงิน สลิป หนังสือรับรอง', Icons.description_outlined),
      if (_seesPay) ('payroll', 'เงินเดือน', 'งวดที่ปิดแล้ว', Icons.payments_outlined),
    ];
    return SubPage(
      title: 'รายงาน Excel',
      trailing: managerPill(),
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        const Text('ดาวน์โหลดข้อมูลรายเดือน', style: TextStyle(fontSize: 13, color: mMuted)),
        const SizedBox(height: 12),
        Container(
          decoration: mCard(),
          child: Row(children: [
            IconButton(onPressed: () => setState(() => _month = _shift(_month, -1)), icon: const Icon(Icons.chevron_left)),
            Expanded(child: Text(_thMonth(_month), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
            _month.compareTo(_cur) < 0 ? IconButton(onPressed: () => setState(() => _month = _shift(_month, 1)), icon: const Icon(Icons.chevron_right)) : const SizedBox(width: 48),
          ]),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
          onPressed: _busy != null ? null : () => _get('all'),
          icon: const Icon(Icons.download, size: 18),
          label: Text(_busy == 'all' ? 'กำลังเตรียมไฟล์…' : 'ดาวน์โหลดทั้งหมด (${items.length} ชีต)'),
        ),
        const SizedBox(height: 12),
        for (final it in items)
          GestureDetector(
            onTap: _busy != null ? null : () => _get(it.$1),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: mCard(),
              child: Row(children: [
                Container(width: 40, height: 40, decoration: BoxDecoration(color: const Color(0xFFFFF6C8), borderRadius: BorderRadius.circular(12)), child: Icon(it.$4, size: 20)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(it.$2, style: const TextStyle(fontWeight: FontWeight.w700)), Text(it.$3, style: const TextStyle(fontSize: 12, color: mMuted))])),
                _busy == it.$1 ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download, size: 18, color: mMuted),
              ]),
            ),
          ),
      ]),
    );
  }
}
