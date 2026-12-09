import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/ui.dart';
import 'manager_forms.dart';

/// Audit log, executives only (web /m/audit).
class ManagerAuditScreen extends StatefulWidget {
  const ManagerAuditScreen({super.key});
  @override
  State<ManagerAuditScreen> createState() => _State();
}

class _State extends State<ManagerAuditScreen> {
  List? _rows;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await Api.managerAudit();
      if (mounted) setState(() => _rows = d['rows']);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  String _when(String iso) => DateFormat('d/M/yy HH:mm').format(DateTime.parse(iso).toUtc().add(const Duration(hours: 7)));

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'ประวัติการใช้งาน',
        trailing: managerPill(),
        child: _error.isNotEmpty
            ? Center(child: Text(_error, style: const TextStyle(color: mMuted)))
            : _rows == null
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                      const Text('60 รายการล่าสุด · เห็นเฉพาะผู้บริหาร', style: TextStyle(fontSize: 13, color: mMuted)),
                      const SizedBox(height: 12),
                      for (final r in _rows!.cast<Map>())
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: mCard(),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r['action'], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            Text('${r['who']} · ${_when(r['at'])}', style: const TextStyle(fontSize: 12, color: mMuted)),
                            if ((r['detail'] as String).isNotEmpty) Text(r['detail'], style: const TextStyle(fontSize: 12, color: mMuted)),
                          ]),
                        ),
                    ]),
                  ),
      );
}
