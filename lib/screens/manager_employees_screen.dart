import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'manager_employee_form.dart';
import 'manager_employee_screen.dart';

/// Active staff list with search and branch filter (web /m/employees).
class ManagerEmployeesScreen extends StatefulWidget {
  const ManagerEmployeesScreen({super.key});
  @override
  State<ManagerEmployeesScreen> createState() => _ManagerEmployeesScreenState();
}

class _ManagerEmployeesScreenState extends State<ManagerEmployeesScreen> {
  final _q = TextEditingController();
  String _branch = '';
  Map<String, dynamic>? _d;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    const dev = String.fromEnvironment('DEV_EMP'); // dev only: open an employee on launch
    if (dev.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => Navigator.push(context, MaterialPageRoute(builder: (_) => dev == 'new' ? const ManagerEmployeeForm() : dev.startsWith('edit:') ? ManagerEmployeeForm(id: dev.substring(5)) : ManagerEmployeeScreen(id: dev))));
  }

  Future<void> _load() async {
    try {
      final d = await Api.managerEmployees(_q.text.trim(), _branch);
      if (mounted) setState(() { _d = d; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Widget _chip(String label, bool on, VoidCallback tap) => GestureDetector(
        onTap: tap,
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(color: on ? brandInk : Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: on ? brandInk : const Color(0xFFE2E2DC))),
          child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? brandYellow : const Color(0xFF41434A))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final rows = (d?['rows'] as List?)?.cast<Map>() ?? const [];
    final branches = (d?['branches'] as List?)?.cast<Map>() ?? const [];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        Row(children: [
          const Expanded(child: Text('พนักงาน', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () async {
              final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const ManagerEmployeeForm()));
              if (ok == true) _load();
            },
            child: const Text('+ เพิ่ม'),
          ),
        ]),
        Padding(padding: const EdgeInsets.only(top: 2, bottom: 14), child: Text(d == null ? '' : '${d['total']} คนที่ทำงานอยู่', style: const TextStyle(fontSize: 13, color: Color(0xFF6B6B66)))),
        TextField(controller: _q, textInputAction: TextInputAction.search, onSubmitted: (_) => _load(), decoration: const InputDecoration(hintText: 'ค้นหาชื่อ รหัส หรือตำแหน่ง')),
        const SizedBox(height: 12),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _chip('ทุกสาขา', _branch.isEmpty, () { setState(() => _branch = ''); _load(); }),
          for (final b in branches) _chip(b['name'] as String, _branch == b['id'], () { setState(() => _branch = b['id'] as String); _load(); }),
        ])),
        const SizedBox(height: 14),
        if (_error != null) Padding(padding: const EdgeInsets.all(28), child: Center(child: Text(_error!, style: const TextStyle(color: Color(0xFFA32B39)))))
        else if (d == null) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else if (rows.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('ไม่พบพนักงาน', style: TextStyle(color: Color(0xFF8A8A84)))))
        else for (final r in rows) GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerEmployeeScreen(id: r['id'] as String))),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFECECE8))),
            child: Row(children: [
              StaffAvatar(id: r['id'] as String, ini: r['ini'] as String, photo: r['photo'] == true), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text('${r['code']} · ${r['position']} · ${r['branch']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xFF6B6B66))),
              ])),
              if ((r['nickname'] as String).isNotEmpty) ...[const SizedBox(width: 8), softBadge(r['nickname'] as String, const Color(0xFFEEEEEE), const Color(0xFF555555))],
            ]),
          ),
        ),
      ]),
    );
  }
}
