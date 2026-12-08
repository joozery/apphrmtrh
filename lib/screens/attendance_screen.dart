import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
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

  static const _labels = {'present': 'ปกติ', 'late': 'สาย', 'leave': 'ลา', 'absent': 'ขาด', 'off': 'วันหยุด', 'holiday': 'วันหยุดบริษัท'};
  static const _colors = {'present': Colors.green, 'late': Colors.orange, 'leave': Colors.blue, 'absent': Colors.red};

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
            Text(thaiMonth(DateFormat('yyyy-MM').format(_month))),
            IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
          ]),
          centerTitle: true,
        ),
        body: _error != null
            ? Center(child: Text(_error!))
            : _rows == null
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows!.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows![i];
                      final status = '${r['status']}';
                      return Card(
                        child: ListTile(
                          title: Text(DateFormat('EEE d MMM', 'th').format(DateTime.parse('${r['date']}'))),
                          subtitle: Text('${r['checkIn'] ?? '--:--'} – ${r['checkOut'] ?? '--:--'}'),
                          trailing: Text(_labels[status] ?? status, style: TextStyle(fontWeight: FontWeight.w700, color: _colors[status] ?? Colors.black45)),
                        ),
                      );
                    },
                  ),
      );
}
