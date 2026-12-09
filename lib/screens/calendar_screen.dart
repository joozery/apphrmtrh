import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';

const _leaveName = {'annual': 'ลาพักร้อน', 'sick': 'ลาป่วย', 'personal': 'ลากิจ', 'other': 'ลาอื่น ๆ'};

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  Map<String, dynamic>? _d;
  String? _error;
  String? _selected;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _d = null; _error = null; });
    try {
      final d = await Api.calendar(DateFormat('yyyy-MM').format(_month));
      if (mounted) setState(() => _d = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _shift(int by) { _month = DateTime(_month.year, _month.month + by); _selected = null; _load(); }

  String _key(int day) => '${DateFormat('yyyy-MM').format(_month)}-${day.toString().padLeft(2, '0')}';

  /// Colour dot for a day: holiday, leave, attendance status or day off.
  Color? _dot(String date, Map d) {
    if ((d['holidays'] as List).any((h) => h['date'] == date)) return const Color(0xFFB6402F);
    if ((d['leaves'] as List).any((l) => (l['start'] as String).compareTo(date) <= 0 && (l['end'] as String).compareTo(date) >= 0)) return const Color(0xFF2E60A0);
    final r = (d['records'] as List).cast<Map>().where((r) => r['date'] == date);
    if (r.isEmpty) return null;
    switch (r.first['status']) {
      case 'present': return const Color(0xFF218358);
      case 'late': return const Color(0xFFD99A00);
      case 'absent': return const Color(0xFFCD2B31);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_error != null) {
      body = Center(child: Text(_error!));
    } else if (_d == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final d = _d!;
      final first = DateTime(_month.year, _month.month, 1);
      final days = DateUtils.getDaysInMonth(_month.year, _month.month);
      final offset = first.weekday % 7; // week starts on Sunday
      final today = d['today'] as String;
      final dayOff = d['dayOff'] as int?; // 0 = Sunday … 6 = Saturday
      final upcoming = (d['upcoming'] as List).cast<Map>();
      body = ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
          Text(thaiMonth(DateFormat('yyyy-MM').format(_month)), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
        ]),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: lineColor)),
          child: Column(children: [
            Row(children: [for (final w in ['อา', 'จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส']) Expanded(child: Center(child: Text(w, style: const TextStyle(fontSize: 12, color: mutedText, fontWeight: FontWeight.w600))))]),
            const SizedBox(height: 6),
            GridView.count(
              crossAxisCount: 7, padding: EdgeInsets.zero, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), childAspectRatio: 1,
              children: [
                for (var i = 0; i < offset; i++) const SizedBox(),
                for (var day = 1; day <= days; day++) _cell(day, today, dayOff, d),
              ],
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 4, children: const [
          _Legend(Color(0xFF218358), 'ตรงเวลา'), _Legend(Color(0xFFD99A00), 'มาสาย'), _Legend(Color(0xFFCD2B31), 'ขาดงาน'),
          _Legend(Color(0xFF2E60A0), 'ลา'), _Legend(Color(0xFFB6402F), 'วันหยุดบริษัท'),
        ]),
        if (_selected != null) _detail(_selected!, d),
        const SizedBox(height: 18),
        const Text('วันหยุดบริษัทที่กำลังจะถึง', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (upcoming.isEmpty) const Text('ยังไม่มีวันหยุดที่ประกาศไว้', style: TextStyle(color: mutedText, fontSize: 13)),
        for (final h in upcoming) _holiday(h, today),
      ]);
    }
    return SubPage(title: 'ปฏิทิน', child: body);
  }

  Widget _cell(int day, String today, int? dayOff, Map d) {
    final date = _key(day);
    final isToday = date == today;
    final sel = date == _selected;
    final off = dayOff != null && DateTime.parse(date).weekday % 7 == dayOff;
    final dot = _dot(date, d);
    return InkWell(
      onTap: () => setState(() => _selected = sel ? null : date),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: sel ? brandInk : isToday ? brandYellow : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$day', style: TextStyle(fontSize: 14, fontWeight: isToday || sel ? FontWeight.w800 : FontWeight.w500, color: sel ? Colors.white : off ? const Color(0xFFB0B0AA) : brandInk)),
          const SizedBox(height: 2),
          Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: dot)),
        ]),
      ),
    );
  }

  Widget _detail(String date, Map d) {
    final lines = <String>[];
    for (final h in (d['holidays'] as List)) { if (h['date'] == date) lines.add('วันหยุด: ${h['name']}'); }
    for (final l in (d['leaves'] as List)) {
      if ((l['start'] as String).compareTo(date) <= 0 && (l['end'] as String).compareTo(date) >= 0) {
        lines.add('${_leaveName[l['type']] ?? 'ลา'} (${statusLabel[l['status']] ?? l['status']})');
      }
    }
    for (final r in (d['records'] as List)) {
      if (r['date'] == date) {
        final late = (r['lateMinutes'] ?? 0) as num;
        lines.add('เข้างาน ${r['checkIn'] ?? '-'} · ออกงาน ${r['checkOut'] ?? '-'}${late > 0 ? ' · สาย $late นาที' : ''}');
      }
    }
    for (final t in (d['tasks'] as List)) { if (t['date'] == date) lines.add('งานครบกำหนด: ${t['title']}'); }
    return Container(
      margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.all(14), width: double.infinity,
      decoration: BoxDecoration(color: const Color(0xFFFFF6C8), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(thaiDate(date), style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        if (lines.isEmpty) const Text('ไม่มีรายการ', style: TextStyle(color: mutedText, fontSize: 13)),
        for (final l in lines) Padding(padding: const EdgeInsets.only(top: 2), child: Text(l, style: const TextStyle(fontSize: 13))),
      ]),
    );
  }

  Widget _holiday(Map h, String today) {
    final date = DateTime.parse(h['date'] as String);
    final diff = date.difference(DateTime.parse(today)).inDays;
    return Container(
      margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: lineColor)),
      child: Row(children: [
        Container(
          width: 48, height: 48, alignment: Alignment.center,
          decoration: BoxDecoration(color: const Color(0xFFFBE9E5), borderRadius: BorderRadius.circular(12)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('${date.day}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFFB6402F))),
            Text(thaiMonths[date.month - 1].substring(0, thaiMonths[date.month - 1].length > 4 ? 4 : null), style: const TextStyle(fontSize: 10, color: Color(0xFFB6402F))),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(h['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('${thaiDate(h['date'] as String)} · ${diff == 0 ? 'วันนี้' : 'อีก $diff วัน'}', style: const TextStyle(fontSize: 12, color: mutedText)),
        ])),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: mutedText)),
      ]);
}
