import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/widgets.dart';
import 'manager_announcements_screen.dart' show confirmDialog;

const mLine = Color(0xFFECECE8);
const mMuted = Color(0xFF6B6B66);
final _ymd = DateFormat('yyyy-MM-dd');

BoxDecoration mCard() => BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: mLine));

/// Active staff dropdown ("code · name"), loaded from the manager employees API.
class StaffPicker extends StatefulWidget {
  const StaffPicker({super.key, required this.onChanged});
  final ValueChanged<String?> onChanged;
  @override
  State<StaffPicker> createState() => _StaffPickerState();
}

class _StaffPickerState extends State<StaffPicker> {
  List _rows = [];
  String? _value;
  @override
  void initState() {
    super.initState();
    Api.managerEmployees('', '').then((r) { if (mounted) setState(() => _rows = r['rows']); }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        initialValue: _value,
        isExpanded: true,
        hint: const Text('เลือกพนักงาน'),
        items: [for (final e in _rows) DropdownMenuItem(value: e['id'] as String, child: Text('${e['code']} · ${e['name']}', overflow: TextOverflow.ellipsis))],
        onChanged: (v) { setState(() => _value = v); widget.onChanged(v); },
      );
}

Widget dateButton(String label, DateTime? d, VoidCallback onTap) =>
    OutlinedButton(onPressed: onTap, child: Text(d == null ? label : '$label ${thaiShort(_ymd.format(d))}'));

Future<DateTime?> pickDate(BuildContext c, DateTime? initial, {DateTime? first}) {
  final now = DateTime.now();
  return showDatePicker(context: c, initialDate: initial ?? now, firstDate: first ?? DateTime(now.year - 1), lastDate: DateTime(now.year + 2, 12, 31));
}

String ymd(DateTime d) => _ymd.format(d);

Widget errorLine(String e) => e.isEmpty ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(top: 8), child: Text(e, style: const TextStyle(color: Color(0xFFCD2B31), fontSize: 13)));

/// Confirm → run → pop(true) on success; shows the API error inline otherwise.
Future<String?> confirmAndSend(BuildContext context, String title, String desc, String label, Future<void> Function() run) async {
  if (!await confirmDialog(context, title, desc, label)) return null;
  try {
    await run();
    return '';
  } on ApiException catch (e) {
    return e.message;
  }
}
