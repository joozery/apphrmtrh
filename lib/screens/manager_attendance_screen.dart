import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'manager_employee_screen.dart';

const _filters = [('all', 'ทั้งหมด'), ('present', 'ตรงเวลา'), ('late', 'มาสาย'), ('absent', 'ไม่พบการสแกน'), ('leave', 'ลา'), ('off', 'วันหยุด')];
const _status = {
  'present': ('ตรงเวลา', Color(0xFFE4F6EC), Color(0xFF218358)),
  'late': ('มาสาย', Color(0xFFFFF3D0), Color(0xFF9A6700)),
  'absent': ('ขาดงาน', Color(0xFFFDE8E8), Color(0xFFCD2B31)),
  'leave': ('ลา', Color(0xFFE6F0FF), Color(0xFF0B5CCB)),
  'off': ('วันหยุด', Color(0xFFEEEEEE), Color(0xFF555555)),
};

/// Everyone's attendance for one day (web /m/attendance).
class ManagerAttendanceScreen extends StatefulWidget {
  const ManagerAttendanceScreen({super.key});
  @override
  State<ManagerAttendanceScreen> createState() => _ManagerAttendanceScreenState();
}

class _ManagerAttendanceScreenState extends State<ManagerAttendanceScreen> {
  String? _date;
  String _filter = 'all', _q = '', _branch = '';
  Map<String, dynamic>? _d;
  String? _error;

  @override
  void initState() { super.initState(); attendanceFilter.addListener(_onFilter); _load(); }
  @override
  void dispose() { attendanceFilter.removeListener(_onFilter); super.dispose(); }
  void _onFilter() { final f = attendanceFilter.value; if (f != null && mounted) { attendanceFilter.value = null; setState(() => _filter = f); } }

  Future<void> _load() async {
    try {
      final d = await Api.managerAttendance(_date ?? '');
      if (mounted) setState(() { _d = d; _date = d['date'] as String; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _shift(int days) {
    final d = DateTime.parse(_date!).add(Duration(days: days));
    setState(() { _date = d.toIso8601String().substring(0, 10); _d = null; });
    _load();
  }

  Future<void> _pick() async {
    final today = DateTime.parse(_d!['today'] as String);
    final p = await showDatePicker(context: context, initialDate: DateTime.parse(_date!), firstDate: DateTime(2024), lastDate: today, locale: const Locale('th'));
    if (p != null) { setState(() { _date = p.toIso8601String().substring(0, 10); _d = null; }); _load(); }
  }

  Widget _chip(String key, String label, int n) {
    final on = _filter == key;
    final fg = on ? brandYellow : const Color(0xFF41434A);
    return GestureDetector(
      onTap: () => setState(() => _filter = key),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(color: on ? brandInk : Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: on ? brandInk : const Color(0xFFE2E2DC))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
          Padding(padding: const EdgeInsets.only(left: 6), child: Opacity(opacity: .7, child: Text('$n', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg)))),
        ]),
      ),
    );
  }

  Widget _navBtn(Widget child, VoidCallback? tap, {double? width}) => GestureDetector(
        onTap: tap,
        child: Container(
          height: 40, width: width, constraints: const BoxConstraints(minWidth: 40), alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E2DC))),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final rows = (d?['rows'] as List?)?.cast<Map>() ?? const [];
    final today = d?['today'] as String?;
    final isToday = _date != null && _date == today;
    int count(String k) => k == 'all' ? rows.length : rows.where((r) => r['status'] == k).length;
    final branches = {for (final r in rows) if ((r['branch'] as String?)?.isNotEmpty ?? false) r['branch'] as String}.toList()..sort();
    final q = _q.trim().toLowerCase();
    final shown = rows.where((r) => (_filter == 'all' || r['status'] == _filter) && (_branch.isEmpty || r['branch'] == _branch) && (q.isEmpty || '${r['name']} ${r['code']} ${r['position'] ?? ''}'.toLowerCase().contains(q))).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        const Text('การลงเวลา', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Padding(padding: const EdgeInsets.only(top: 2, bottom: 14), child: Text(_date == null ? '' : '${thaiDate(_date!)}${isToday ? ' · วันนี้' : ''}${d?['holiday'] != null ? ' · ${d!['holiday']}' : ''}', style: const TextStyle(fontSize: 13, color: Color(0xFF6B6B66)))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _navBtn(const Text('‹', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)), _date == null ? null : () => _shift(-1)),
          _navBtn(Text(_date == null ? '–' : thaiShort(_date!), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)), d == null ? null : _pick),
          isToday || _date == null ? const SizedBox(width: 40) : _navBtn(const Text('›', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)), () => _shift(1)),
        ]),
        const SizedBox(height: 14),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final f in _filters) _chip(f.$1, f.$2, count(f.$1))])),
        const SizedBox(height: 10),
        TextField(onChanged: (v) => setState(() => _q = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search, size: 20), hintText: 'ค้นหาชื่อ / รหัส / ตำแหน่ง', isDense: true)),
        if (branches.length > 1) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: DropdownButtonFormField<String>(
            initialValue: _branch, isDense: true,
            items: [const DropdownMenuItem(value: '', child: Text('ทุกสาขา')), for (final b in branches) DropdownMenuItem(value: b, child: Text(b))],
            onChanged: (v) => setState(() => _branch = v ?? ''),
          ),
        ),
        const SizedBox(height: 14),
        if (_error != null) Padding(padding: const EdgeInsets.all(28), child: Center(child: Text(_error!, style: const TextStyle(color: Color(0xFFA32B39)))))
        else if (d == null) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else if (shown.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('ไม่มีรายการ', style: TextStyle(color: Color(0xFF8A8A84)))))
        else for (final r in shown) _row(r, isToday),
      ]),
    );
  }

  Widget _row(Map r, bool isToday) {
    final st = r['status'] as String;
    final badge = st == 'absent' && isToday ? softBadge('ยังไม่สแกน', const Color(0xFFEEEEEE), const Color(0xFF555555)) : softBadge(_status[st]!.$1, _status[st]!.$2, _status[st]!.$3);
    final time = r['checkIn'] != null ? '${r['checkIn']} – ${r['checkOut'] ?? 'ยังไม่ออกงาน'}' : '—';
    final late = (r['lateMinutes'] as int) > 0 ? ' · สาย ${r['lateMinutes']} น.' : '';
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerEmployeeScreen(id: r['id'] as String))),
      child: Container(
      margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFECECE8))),
      child: Row(children: [
        StaffAvatar(id: r['id'] as String, ini: r['ini'] as String, photo: r['photo'] == true), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          Text('${r['branch']} · $time$late', style: const TextStyle(fontSize: 12, color: Color(0xFF6B6B66))),
        ])),
        const SizedBox(width: 8), badge,
      ]),
    ));
  }
}
