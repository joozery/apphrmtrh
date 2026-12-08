import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';

class PayslipsScreen extends StatefulWidget {
  const PayslipsScreen({super.key});
  @override
  State<PayslipsScreen> createState() => _PayslipsScreenState();
}

class _PayslipsScreenState extends State<PayslipsScreen> {
  List? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    Api.payslips().then((r) { if (mounted) setState(() => _rows = r); }).catchError((e) { if (mounted) setState(() => _error = '$e'); });
  }

  Widget _lines(String title, List lines) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
        for (final l in lines.cast<Map>().where((l) => (l['amount'] as num) != 0))
          Row(children: [Expanded(child: Text('${l['label']}')), Text(baht(l['amount'] as num))]),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('สลิปเงินเดือน'), centerTitle: true),
        body: _error != null
            ? Center(child: Text(_error!))
            : _rows == null
                ? const Center(child: CircularProgressIndicator())
                : _rows!.isEmpty
                    ? const Center(child: Text('ยังไม่มีสลิปเงินเดือน'))
                    : ListView(padding: const EdgeInsets.all(16), children: [
                        for (final s in _rows!.cast<Map>()) Padding(padding: const EdgeInsets.only(bottom: 10), child: Card(child: ExpansionTile(
                          shape: const Border(),
                          title: Text('เดือน ${s['month']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('สุทธิ ${baht(s['net'] as num)}'),
                          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          children: [
                            _lines('รายได้', s['earnings'] as List),
                            _lines('รายการหัก', [
                              ...(s['deductions'] as List),
                              if ((s['sso'] as num) != 0) {'label': 'ประกันสังคม', 'amount': s['sso']},
                              if ((s['absentDeduction'] as num) != 0) {'label': 'หักขาดงาน', 'amount': s['absentDeduction']},
                            ]),
                            const Divider(height: 24),
                            Row(children: [const Expanded(child: Text('สุทธิ', style: TextStyle(fontWeight: FontWeight.w800))), Text(baht(s['net'] as num), style: const TextStyle(fontWeight: FontWeight.w800))]),
                          ],
                        ))),
                      ]),
      );
}
