import 'package:flutter/material.dart';
import 'tasks_screen.dart';
import 'calendar_screen.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';

String hhmm(String? iso) {
  if (iso == null) return '—';
  return DateFormat('HH:mm').format(DateTime.parse(iso).toUtc().add(const Duration(hours: 7)));
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onGo});
  final void Function(int tab) onGo;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _busy = false;
  final _auth = LocalAuthentication();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final d = await Api.home();
      if (mounted) setState(() { _data = d; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _punch(String type) async {
    try {
      if (await _auth.isDeviceSupported()) {
        if (!await _auth.authenticate(localizedReason: 'ยืนยันตัวตนเพื่อลงเวลา')) return;
      }
    } catch (_) { return; }
    setState(() => _busy = true);
    try {
      await Api.punch(type);
      await _load();
      if (mounted) toast(context, type == 'check-in' ? 'ลงเวลาเข้างานแล้ว' : 'ลงเวลาออกงานแล้ว');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return Center(child: _error == null ? const CircularProgressIndicator(color: brandInk) : Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_error!), const SizedBox(height: 12), FilledButton(onPressed: _load, child: const Text('ลองใหม่')),
      ]));
    }
    final emp = d['employee'] as Map;
    final punch = d['punch'] as Map?;
    final shift = d['shift'] as Map;
    final sum = d['summary'] as Map;
    final slip = d['latestSlip'] as Map?;
    final news = (d['news'] as List).cast<Map>();
    final checkedIn = punch != null;
    final checkedOut = punch?['checkOut'] != null;
    final status = checkedOut ? 'ออกงานแล้ว' : checkedIn ? 'เข้างานแล้ว' : 'ยังไม่สแกน';

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 28), children: [
        // Greeting hero with team photo
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 104, color: const Color(0xFFFFF6C8),
            child: Stack(children: [
              Positioned(right: 0, top: 0, bottom: 0, width: 115, child: Image.asset('assets/img/tyre-space-team.webp', fit: BoxFit.cover, alignment: const Alignment(0, -0.25))),
              Positioned(right: 0, top: 0, bottom: 0, width: 115, child: const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFFFF6C8), Color(0x00FFF6C8)], stops: [0, 0.5])))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: 0.74, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(thaiDate(d['today'] as String), style: const TextStyle(fontSize: 13, color: mutedText)),
                  Text('สวัสดี คุณ${emp['firstName']}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.4)),
                  Text('${emp['position']} · ${emp['branch']}', style: const TextStyle(fontSize: 13, color: mutedText)),
                ]))),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        // Today's attendance (dark card)
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const RadialGradient(center: Alignment.topRight, radius: 1.1, colors: [Color(0xFF2E2A0B), Color(0xFF161616)], stops: [0, 0.65]),
            boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 16, offset: Offset(0, 6))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [Icon(LucideIcons.clock3, size: 19, color: Colors.white), SizedBox(width: 7), Text('เวลาทำงานวันนี้', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700))]),
                const SizedBox(height: 3),
                Text('กะ ${shift['start']}–${shift['end']} น.', style: const TextStyle(color: Color(0xFFECECEC), fontSize: 13)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                child: Text(status, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: checkedIn ? const Color(0xFF218358) : const Color(0xFF5F5F5F))),
              ),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              _timeBox(LucideIcons.logIn, 'เข้างาน', hhmm(punch?['checkIn'] as String?)),
              const SizedBox(width: 8),
              _timeBox(LucideIcons.logOut, 'ออกงาน', hhmm(punch?['checkOut'] as String?)),
            ]),
            const SizedBox(height: 14),
            if (!checkedOut) ...[
              FilledButton.icon(
                onPressed: _busy ? null : () => _punch(checkedIn ? 'check-out' : 'check-in'),
                icon: const Icon(LucideIcons.fingerprint, size: 18),
                label: Text(checkedIn ? 'ลงเวลาออกงาน' : 'ลงเวลาเข้างาน'),
              ),
              const SizedBox(height: 8),
            ],
            InkWell(
              onTap: () => widget.onGo(2),
              borderRadius: BorderRadius.circular(13),
              child: Container(
                height: 44, padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(color: brandYellow, borderRadius: BorderRadius.circular(13)),
                child: const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('ดูประวัติเวลาเข้างาน', style: TextStyle(color: brandInk, fontSize: 14, fontWeight: FontWeight.w700)),
                  Icon(LucideIcons.arrowRight, size: 18, color: brandInk),
                ]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        // Shortcuts
        Row(children: [
          _shortcut(LucideIcons.calendarClock, 'เวลาเข้างาน', const Color(0xFF111111), () => widget.onGo(2)),
          _shortcut(LucideIcons.clipboardList, 'ลา / เบิก', const Color(0xFF944A17), () => widget.onGo(1)),
          _shortcut(LucideIcons.fileText, 'เอกสาร', const Color(0xFF266B59), () => widget.onGo(3)),
          _shortcut(LucideIcons.listChecks, 'งานของฉัน', const Color(0xFF2E60A0), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasksScreen()))),
          _shortcut(LucideIcons.calendarDays, 'ปฏิทิน', const Color(0xFFB6402F), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarScreen()))),
        ]),
        const SizedBox(height: 18),
        Text('สรุป${thaiMonth(d['month'] as String)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.1,
          children: [
            _stat('มาทำงาน', '${sum['worked']}', 'วัน', 'worked'),
            _stat('มาสาย', '${sum['late']}', 'ครั้ง', 'late'),
            _stat('ลา', '${sum['leave']}', 'วัน', 'leave'),
            _stat('ขาด', '${sum['absent']}', 'วัน', 'absent'),
          ],
        ),
        const SizedBox(height: 18),
        // Payroll card
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('สรุปเงินเดือน', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(slip != null ? thaiMonth(slip['month'] as String) : 'ยังไม่มีรอบที่ปิดแล้ว', style: const TextStyle(fontSize: 13, color: mutedText)),
            ])),
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFFFF6C8), borderRadius: BorderRadius.circular(8)), child: const Icon(LucideIcons.wallet, size: 17)),
          ]),
          const SizedBox(height: 8),
          if (slip != null) ...[
            Text.rich(TextSpan(children: [
              TextSpan(text: baht(slip['net'] as num).substring(1), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const TextSpan(text: ' บาทสุทธิ', style: TextStyle(fontSize: 13, color: mutedText)),
            ])),
            Text('รายได้รวม ${baht(slip['totalEarnings'] as num).substring(1)} บาท · รายการหัก ${baht(slip['totalDeductions'] as num).substring(1)} บาท', style: const TextStyle(fontSize: 13, color: mutedText)),
          ] else
            const Text('สลิปเงินเดือนจะแสดงที่นี่เมื่อฝ่ายบุคคลปิดรอบเงินเดือน', style: TextStyle(fontSize: 13, color: mutedText)),
          const SizedBox(height: 12),
          Row(children: [
            FilledButton.tonal(
              onPressed: () => widget.onGo(3),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 38), backgroundColor: const Color(0xFFFFF6C8), padding: const EdgeInsets.symmetric(horizontal: 14)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [Text('ดูเอกสาร'), SizedBox(width: 6), Icon(LucideIcons.arrowRight, size: 15)]),
            ),
            TextButton(onPressed: () => widget.onGo(1), child: const Text('ขอเบิกล่วงหน้า', style: TextStyle(color: brandInk, fontWeight: FontWeight.w600))),
          ]),
        ]))),
        if (news.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text('ข่าวสารบริษัท', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final n in news.take(3)) Padding(padding: const EdgeInsets.only(bottom: 8), child: Container(
            width: double.infinity, padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0x14000000), borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${n['title']}', style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('${n['body']}', style: const TextStyle(fontSize: 14)),
              Text('${n['createdAt']}'.substring(0, 10), style: const TextStyle(fontSize: 12, color: mutedText)),
            ]),
          )),
        ],
      ]),
    );
  }

  Widget _timeBox(IconData icon, String label, String value) => Expanded(child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: const Color(0x12FFFFFF), border: Border.all(color: const Color(0x29FFFFFF)), borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(icon, size: 16, color: const Color(0xFFECECEC)), const SizedBox(width: 6), Text(label, style: const TextStyle(color: Color(0xFFECECEC), fontSize: 13))]),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
        ]),
      ));

  Widget _shortcut(IconData icon, String label, Color color, VoidCallback? onTap) => Expanded(child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(14),
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [
          Container(width: 49, height: 49, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: lineColor)), child: Icon(icon, size: 23, color: color)),
          const SizedBox(height: 6),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ])),
      ));

  Widget _stat(String label, String value, String unit, String image) => Card(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF41434A))),
            Text.rich(TextSpan(children: [TextSpan(text: '$value ', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)), TextSpan(text: unit, style: const TextStyle(fontSize: 14, color: mutedText))])),
          ]),
          Image.asset('assets/attendance/$image.webp', width: 44, height: 44),
        ]),
      ));
}
