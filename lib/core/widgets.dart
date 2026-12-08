import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'theme.dart';

/// Logo + "HR" chip, same as the web WooBrand.
class WooBrand extends StatelessWidget {
  const WooBrand({super.key, this.inverse = false, this.height = 32});
  final bool inverse;
  final double height;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        SvgPicture.asset(inverse ? 'assets/img/tyre-space-logo-inverse.svg' : 'assets/img/tyre-space-logo.svg', height: height),
        const SizedBox(width: 6),
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text('HR', style: GoogleFonts.notoSansThai(fontSize: height * 0.4, fontWeight: FontWeight.w800, color: inverse ? brandYellow : brandInk)),
        ),
      ]);
}

/// Black rounded header with the logo and bell (web .employee-header).
class AppHeader extends StatelessWidget {
  const AppHeader({super.key});
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Container(
        padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 8, 18, 10),
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          gradient: LinearGradient(colors: [Color(0xFF111111), Color(0xFF000000)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 24, offset: Offset(0, 8), spreadRadius: -12)],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const WooBrand(inverse: true),
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x1AFFFFFF), border: Border.all(color: const Color(0x2EFFFFFF))),
            child: const Icon(LucideIcons.bell, size: 17, color: Colors.white),
          ),
        ]),
      ));
}

const thaiMonths = ['มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน', 'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'];
const thaiDays = ['วันจันทร์', 'วันอังคาร', 'วันพุธ', 'วันพฤหัสบดี', 'วันศุกร์', 'วันเสาร์', 'วันอาทิตย์'];
String thaiDate(String ymd) {
  final d = DateTime.parse(ymd);
  return '${thaiDays[d.weekday - 1]}ที่ ${d.day} ${thaiMonths[d.month - 1]} ${d.year + 543}';
}
String thaiMonth(String ym) => '${thaiMonths[int.parse(ym.substring(5, 7)) - 1]} ${int.parse(ym.substring(0, 4)) + 543}';
