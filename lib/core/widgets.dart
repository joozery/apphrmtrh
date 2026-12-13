import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../screens/notifications_screen.dart';
import 'api.dart';
import 'theme.dart';

/// THR logo (web WooBrand: the wordmark already contains "HR", no extra chip).
class WooBrand extends StatelessWidget {
  const WooBrand({super.key, this.inverse = false, this.height = 40});
  final bool inverse;
  final double height;
  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset(inverse ? 'assets/img/thr-logo-inverse.svg' : 'assets/img/thr-logo.svg', height: height, semanticsLabel: 'THR');
}

/// Black rounded header with the logo and bell (web .employee-header).
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.onBell, this.trailing});
  final VoidCallback? onBell;
  /// Replaces the bell (the manager app shows a role pill instead).
  final Widget? trailing;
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
          const WooBrand(inverse: true, height: 36),
          if (trailing != null) Flexible(child: trailing!) else ValueListenableBuilder<int>(
            valueListenable: unreadNotices,
            builder: (context, n, _) => GestureDetector(
              onTap: onBell ?? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())).then((_) => refreshUnread()),
              child: Stack(clipBehavior: Clip.none, children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x1AFFFFFF), border: Border.all(color: const Color(0x2EFFFFFF))),
                  child: const Icon(LucideIcons.bell, size: 17, color: Colors.white),
                ),
                if (n > 0)
                  Positioned(
                    right: -2, top: -2,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: const Color(0xFFE5484D), borderRadius: BorderRadius.circular(9), border: Border.all(color: const Color(0xFF111111), width: 1.5)),
                      child: Text(n > 99 ? '99+' : '$n', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, height: 1.1)),
                    ),
                  ),
              ]),
            ),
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

/// Unread notification count shown on the bell; refreshed after login, on home load and when returning from the list.
final unreadNotices = ValueNotifier<int>(0);
Future<void> refreshUnread() async {
  try { unreadNotices.value = (await Api.notifications())['unread'] as int; } catch (_) {}
}

/// Set to a tab index to ask the Shell to switch tabs (used by notification taps).
final goToTab = ValueNotifier<int?>(null);

/// Sub-tab of the requests page (0 advance, 1 leave, 2 fix time) to open when jumping there from a notification.
final requestsTab = ValueNotifier<int?>(null);

const _shortMonths = ['ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', 'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'];
/// "9 ธ.ค. 2569" from "2026-12-09".
String thaiShort(String ymd) {
  final d = DateTime.parse(ymd);
  return '${d.day} ${_shortMonths[d.month - 1]} ${d.year + 543}';
}

/// Bottom navigation shared by the employee and manager shells (web .app-nav): one raised yellow centre button.
class AppNav extends StatelessWidget {
  const AppNav({super.key, required this.tabs, required this.index, required this.onTap, this.primary});
  final List<(IconData, String)> tabs;
  final int index;
  final ValueChanged<int> onTap;
  final int? primary;
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: lineColor))),
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        child: SizedBox(height: 70, child: Row(children: [for (var i = 0; i < tabs.length; i++) Expanded(child: _item(i))])),
      );

  Widget _item(int i) {
    final active = i == index;
    final isPrimary = i == primary;
    final (icon, label) = tabs[i];
    return InkWell(
      onTap: () => onTap(i),
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
        if (isPrimary)
          Positioned(
            top: -27,
            child: Container(
              width: 54, height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? brandInk : brandYellow,
                border: Border.all(color: surface, width: 4),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: Icon(icon, size: 24, color: active ? brandYellow : brandInk),
            ),
          ),
        Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (!isPrimary) Icon(icon, size: 21, color: active ? brandInk : mutedText),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: active || isPrimary ? FontWeight.w700 : FontWeight.w500, color: active || isPrimary ? brandInk : mutedText)),
          const SizedBox(height: 8),
        ]),
      ]),
    );
  }
}

/// Manager shell: switch tab (index) and optionally pick the approvals sub-tab (leave|requests|tasks).
final managerGoTab = ValueNotifier<int?>(null);
final approvalsTab = ValueNotifier<String?>(null);

/// Attendance filter requested from the overview (all|present|late|absent|leave|off); the attendance screen consumes it.
final attendanceFilter = ValueNotifier<String?>(null);

/// Round initial avatar for a person without a photo (web StaffAvatar fallback).
class InitialAvatar extends StatelessWidget {
  const InitialAvatar(this.name, {super.key, this.size = 42});
  final String name;
  final double size;

  /// First letter; a Thai leading vowel (เ แ โ ใ ไ) stays with the next character.
  static String initial(String name) {
    final n = name.trim();
    if (n.isEmpty) return '?';
    final c = n.runes.toList();
    final lead = c.first >= 0x0E40 && c.first <= 0x0E44;
    return String.fromCharCodes(lead && c.length > 1 ? c.take(2) : c.take(1));
  }

  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size, alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFFF3B0)),
        child: Text(initial(name), style: TextStyle(fontWeight: FontWeight.w800, color: const Color(0xFF7A5B00), fontSize: size * 0.4)),
      );
}

/// Profile photo (bearer-authenticated) with the initial as fallback; used for staff in the manager app.
class StaffAvatar extends StatelessWidget {
  const StaffAvatar({super.key, required this.id, required this.ini, required this.photo, this.size = 42});
  final String id, ini;
  final bool photo;
  final double size;
  @override
  Widget build(BuildContext context) {
    final fallback = InitialAvatar(ini, size: size);
    if (!photo) return fallback;
    return ClipOval(
      child: Image.network(Api.managerPhotoUrl(id), headers: Api.authHeaders, width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback, loadingBuilder: (_, child, p) => p == null ? child : fallback),
    );
  }
}
