import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// HR / executive overview (web /m): today's scan rate, pending approvals, 7-day trend, people to follow up, news.
class ManagerHomeScreen extends StatefulWidget {
  const ManagerHomeScreen({super.key});
  @override
  State<ManagerHomeScreen> createState() => _ManagerHomeScreenState();
}

class _ManagerHomeScreenState extends State<ManagerHomeScreen> {
  Map<String, dynamic>? _d;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final d = await Api.managerOverview();
      if (mounted) setState(() { _d = d; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  static const _card = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(16)), border: Border.fromBorderSide(BorderSide(color: Color(0xFFECECE8))));
  static const _muted = TextStyle(fontSize: 12, color: Color(0xFF6B6B66));

  void _approvals(String tab) { approvalsTab.value = tab; managerGoTab.value = 1; }

  Widget _head(String title, {String? link, VoidCallback? onLink, String? trailing}) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        if (link != null) GestureDetector(onTap: onLink, child: Text(link, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF7A5B00)))),
        if (trailing != null) Text(trailing, style: _muted),
      ]);

  Widget _stat(String big, String? small, String label) => Expanded(
        child: Column(children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: big, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1)),
            if (small != null) TextSpan(text: small, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0x80FFFFFF))),
          ])),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xA6FFFFFF))),
        ]),
      );

  Widget _hero(Map d) {
    final working = d['working'] as int, scanned = d['scanned'] as int;
    final pct = working == 0 ? 0 : (scanned / working * 100).round();
    final h = DateTime.now().toUtc().add(const Duration(hours: 7)).hour;
    final greet = h < 12 ? 'อรุณสวัสดิ์' : h < 17 ? 'สวัสดีตอนบ่าย' : 'สวัสดีตอนเย็น';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C1C1C), Color(0xFF000000)]),
        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 28, offset: Offset(0, 12), spreadRadius: -14)],
      ),
      child: Column(children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(greet, style: const TextStyle(fontSize: 13, color: Color(0xB3FFFFFF))),
            Padding(padding: const EdgeInsets.only(top: 2, bottom: 4), child: Text(d['name'] as String, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white))),
            Text('${thaiDate(d['today'] as String)}${d['holiday'] != null ? ' · ${d['holiday']}' : ''}', style: const TextStyle(fontSize: 12, color: Color(0x99FFFFFF))),
          ])),
          SizedBox(width: 84, height: 84, child: Stack(alignment: Alignment.center, children: [
            CustomPaint(size: const Size(84, 84), painter: _Ring(pct / 100)),
            Text('$pct%', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: brandYellow)),
          ])),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.only(top: 14),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0x1FFFFFFF)))),
          child: Row(children: [
            _stat('$scanned', '/$working', 'สแกนแล้ว'),
            _stat('${d['late']}', null, 'มาสาย'),
            _stat('${d['missing']}', null, 'ยังไม่สแกน'),
            _stat('${d['leave']}', null, 'ลา'),
          ]),
        ),
      ]),
    );
  }

  Widget _todo(String label, int n, String tab) => Expanded(
        child: GestureDetector(
          onTap: () => _approvals(tab),
          child: Container(
            margin: EdgeInsets.only(right: tab == 'tasks' ? 0 : 8),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: n > 0 ? const Color(0xFFFFF3B0) : const Color(0xFFF6F6F4), borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              Text('$n', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.1, color: Color(0xFF111111))),
              Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: n > 0 ? const Color(0xFF6B4E00) : const Color(0xFF41434A))),
            ]),
          ),
        ),
      );

  Widget _bars(List week, String today) {
    final live = week.where((w) => w['off'] != true).toList();
    final avg = live.isEmpty ? 0 : (live.fold<int>(0, (a, w) => a + (w['pct'] as int)) / live.length).round();
    return Container(
      padding: const EdgeInsets.all(14), decoration: _card,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _head('อัตราการสแกน 7 วัน', trailing: 'เฉลี่ย $avg%'),
        const SizedBox(height: 10),
        SizedBox(height: 110, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final w in week)
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(w['off'] == true ? '–' : '${w['pct']}%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Container(
                  height: math.max(4, w['off'] == true ? 4 : (w['pct'] as int) * 0.6).toDouble(),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(4)),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: w['date'] == today ? const [Color(0xFFFFDB00), Color(0xFFE6C200)] : const [Color(0xFF22C55E), Color(0xFF16A34A)]),
                  ),
                ),
                const SizedBox(height: 6),
                Text(DateFormat.E('th').format(DateTime.parse(w['date'] as String)), style: const TextStyle(fontSize: 11, color: Color(0xFF6B6B66))),
              ]),
            )),
        ])),
      ]),
    );
  }

  Widget _avatar(String name) => Container(
        width: 38, height: 38, alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFFF3B0)),
        child: Text(_initial(name), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF7A5B00))),
      );

  /// First letter of the name after the title; a Thai leading vowel stays with the next character.
  String _initial(String name) {
    final n = name.replaceFirst(RegExp(r'^(นาย|นางสาว|นาง|น\.ส\.)'), '').trim();
    if (n.isEmpty) return '?';
    final c = n.runes.toList();
    final lead = c.first >= 0x0E40 && c.first <= 0x0E44;
    return String.fromCharCodes(lead && c.length > 1 ? c.take(2) : c.take(1));
  }

  Widget _follow(List rows) => Container(
        padding: const EdgeInsets.all(14), decoration: _card,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _head('ควรติดตามวันนี้'),
          for (var i = 0; i < rows.length; i++) Container(
            margin: EdgeInsets.only(top: i == 0 ? 8 : 0), padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: i == 0 ? null : const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFF0F0EC)))),
            child: Row(children: [
              _avatar(rows[i]['name'] as String), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(rows[i]['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text('${rows[i]['branch']} · ${rows[i]['checkIn'] != null ? 'เข้า ${rows[i]['checkIn']}' : 'ยังไม่สแกน'}', style: _muted),
              ])),
              if (rows[i]['status'] == 'late') softBadgeLate() else softBadgeMissing(),
            ]),
          ),
        ]),
      );

  Widget softBadgeLate() => _badge('มาสาย', const Color(0xFFFFF3D0), const Color(0xFF9A6700));
  Widget softBadgeMissing() => _badge('ยังไม่สแกน', const Color(0xFFFDE8E8), const Color(0xFFCD2B31));
  Widget _badge(String t, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
      );

  Widget _news(List news) => Container(
        padding: const EdgeInsets.all(14), decoration: _card,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _head('ข่าวสารล่าสุด'),
          for (var i = 0; i < news.length; i++) Container(
            width: double.infinity, margin: EdgeInsets.only(top: i == 0 ? 8 : 0), padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: i == 0 ? null : const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFF0F0EC)))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(news[i]['title'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(news[i]['body'] as String, style: _muted),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        if (_error != null) Padding(padding: const EdgeInsets.all(28), child: Center(child: Text(_error!, style: const TextStyle(color: Color(0xFFA32B39)))))
        else if (d == null) const Padding(padding: EdgeInsets.all(60), child: Center(child: CircularProgressIndicator()))
        else ...[
          _hero(d),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14), decoration: _card,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _head('รออนุมัติ', link: 'ดูทั้งหมด', onLink: () => _approvals('leave')),
              const SizedBox(height: 10),
              Row(children: [
                _todo('ใบลา', (d['pending'] as Map)['leave'] as int, 'leave'),
                _todo('คำขอ', (d['pending'] as Map)['request'] as int, 'requests'),
                _todo('งานรอตรวจ', (d['pending'] as Map)['task'] as int, 'tasks'),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          _bars(d['week'] as List, d['today'] as String),
          if ((d['followUp'] as List).isNotEmpty) ...[const SizedBox(height: 14), _follow(d['followUp'] as List)],
          if ((d['news'] as List).isNotEmpty) ...[const SizedBox(height: 14), _news(d['news'] as List)],
        ],
      ]),
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.value);
  final double value;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width * 34 / 80);
    final base = Paint()..style = PaintingStyle.stroke..strokeWidth = size.width * 8 / 80..color = const Color(0x26FFFFFF);
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, base..color = brandYellow..strokeCap = StrokeCap.round);
  }
  @override
  bool shouldRepaint(_Ring old) => old.value != value;
}
