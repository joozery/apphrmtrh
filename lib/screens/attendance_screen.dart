import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<Map>? _rows;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _rows = null; _error = null; });
    try {
      final d = await Api.attendance(DateFormat('yyyy-MM').format(_month));
      if (mounted) setState(() => _rows = (d['records'] as List).cast<Map>().reversed.toList());
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _shift(int by) { _month = DateTime(_month.year, _month.month + by); _load(); }


  @override
  Widget build(BuildContext context) => Column(children: [
        const Align(alignment: Alignment.centerLeft, child: PageTitle('เวลาเข้างาน')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
            Text(thaiMonth(DateFormat('yyyy-MM').format(_month)), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
          ]),
        ),
        Expanded(
          child: _error != null
              ? Center(child: Text(_error!))
              : _rows == null
                  ? const Center(child: CircularProgressIndicator(color: brandInk))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: _rows!.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final r = _rows![i];
                        final status = '${r['status']}';
                        final b = _badge[status] ?? ('$status', const Color(0xFFEEEEEE), const Color(0xFF555555));
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(children: [
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(thaiDate('${r['date']}'), style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text('${r['checkIn'] ?? '—'} – ${r['checkOut'] ?? '—'}', style: const TextStyle(fontSize: 13, color: mutedText)),
                              ])),
                              softBadge(b.$1, b.$2, b.$3),
                            ]),
                          ),
                        );
                      },
                    ),
        ),
      ]);

  static const _badge = {
    'present': ('ตรงเวลา', Color(0xFFE4F6EC), Color(0xFF218358)),
    'late': ('มาสาย', Color(0xFFFFF3D0), Color(0xFF9A6700)),
    'absent': ('ขาดงาน', Color(0xFFFDE8E8), Color(0xFFCD2B31)),
    'leave': ('ลา', Color(0xFFE6F0FF), Color(0xFF2E60A0)),
    'off': ('วันหยุด', Color(0xFFEEEEEE), Color(0xFF666666)),
  };
}
