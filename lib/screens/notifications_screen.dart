import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/widgets.dart';
import 'tasks_screen.dart';

const _tabFor = {'/home': 0, '/requests': 1, '/attendance': 2, '/documents': 3};

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map>? _items;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final d = await Api.notifications();
      if (mounted) setState(() { _items = (d['notices'] as List).cast<Map>(); _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _readAll() async {
    try {
      await Api.readNotices();
      unreadNotices.value = 0;
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  String _when(String ts) {
    final d = DateTime.tryParse(ts)?.toLocal();
    if (d == null) return ts;
    final date = '${d.day} ${thaiMonths[d.month - 1].substring(0, 3)} ${d.year + 543}';
    return ts.length > 10 ? '$date · ${DateFormat('HH:mm').format(d)} น.' : date;
  }

  void _showNews(Map n) {
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, showDragHandle: true,
      builder: (_) => SafeArea(child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((n['title'] as String).replaceFirst('ข่าวสาร: ', ''), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(_when(n['timestamp'] as String), style: const TextStyle(fontSize: 12, color: mutedText)),
          const SizedBox(height: 14),
          Text('${n['body'] ?? ''}', style: const TextStyle(fontSize: 15, height: 1.5)),
        ])),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_error != null) {
      body = Center(child: Text(_error!));
    } else if (_items == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final hasUnread = _items!.any((n) => n['read'] != true);
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          if (hasUnread) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _readAll, child: const Text('อ่านทั้งหมด'))),
          if (_items!.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('ยังไม่มีการแจ้งเตือน', style: TextStyle(color: mutedText)))),
          for (final n in _items!)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                if (n['read'] != true) {
                  setState(() => n['read'] = true);
                  if (unreadNotices.value > 0) unreadNotices.value--;
                  Api.readNotices(n['id'] as String).catchError((_) {});
                }
                if ((n['id'] as String).startsWith('an-')) { _showNews(n); return; }
                final uri = Uri.tryParse(n['href'] as String);
                final tab = _tabFor[uri?.path ?? n['href']];
                const sub = {'advance': 0, 'leave': 1, 'fix': 2};
                final subTab = sub[uri?.queryParameters['tab']];
                if (subTab != null) requestsTab.value = subTab;
                final nav = Navigator.of(context);
                nav.pop();
                if (tab != null) goToTab.value = tab;
                if (uri?.path == '/tasks') nav.push(MaterialPageRoute(builder: (_) => const TasksScreen()));
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: lineColor)),
                child: Row(children: [
                  const Icon(LucideIcons.bell, size: 17),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(n['title'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(_when(n['timestamp'] as String), style: const TextStyle(fontSize: 12, color: mutedText)),
                  ])),
                  if (n['read'] != true) softBadge('ใหม่', const Color(0xFFFFF3D0), const Color(0xFF9A6700)),
                  const SizedBox(width: 4),
                  const Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFF9A9A94)),
                ]),
              ),
            ),
        ]),
      );
    }
    return SubPage(title: 'การแจ้งเตือน', onBell: () {}, child: body);
  }
}
