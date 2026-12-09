import 'package:flutter/material.dart';
import 'api.dart';
import 'theme.dart';
import 'widgets.dart';

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

const statusLabel = {'pending': 'รออนุมัติ', 'approved': 'อนุมัติแล้ว', 'rejected': 'ไม่อนุมัติ'};
const _soft = {
  'pending': (Color(0xFFFFF3D0), Color(0xFF9A6700)),
  'approved': (Color(0xFFE4F6EC), Color(0xFF218358)),
  'rejected': (Color(0xFFFDE8E8), Color(0xFFCD2B31)),
};

Widget softBadge(String label, Color bg, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
    );

Widget statusChip(String s) {
  final c = _soft[s] ?? (const Color(0xFFEEEEEE), const Color(0xFF555555));
  return softBadge(statusLabel[s] ?? s, c.$1, c.$2);
}

String baht(num n) => '฿${n.toStringAsFixed(n % 1 == 0 ? 0 : 2).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}';

/// Page heading like the web <h1> under the shared header.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.flush = false});
  final String title;
  final bool flush;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(flush ? 0 : 16, 20, flush ? 0 : 16, 10),
        child: Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700, height: 1.3)),
      );
}

class InfoCallout extends StatelessWidget {
  const InfoCallout(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFFF6C8), borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline, size: 16, color: Color(0xFF7A5F00)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: Color(0xFF5C4A00)))),
        ]),
      );
}

Future<bool?> openSheet(BuildContext context, Widget form) => showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: Colors.white,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(c).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: form),
      ),
    );

const cardGap = SizedBox(height: 8);
Color get ink => brandInk;

/// A pushed page (not a tab): shared dark header, back arrow + title, then the body.
class SubPage extends StatelessWidget {
  const SubPage({super.key, required this.title, required this.child, this.onBell, this.trailing});
  final VoidCallback? onBell;
  final Widget? trailing;
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: surface,
        body: Column(children: [
          AppHeader(onBell: onBell, trailing: trailing),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 16, 0),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_ios_new, size: 18)),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
            ]),
          ),
          Expanded(child: child),
        ]),
      );
}

/// Role pill shown in the manager header (replaces the bell).
Widget managerPill() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0x1AFFFFFF), borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0x2EFFFFFF))),
      child: Text(Api.managerLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
    );
