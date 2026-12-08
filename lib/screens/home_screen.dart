import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import '../core/api.dart';
import '../core/theme.dart';
import 'login_screen.dart';

String hhmm(String? iso) {
  if (iso == null) return '--:--';
  final d = DateTime.parse(iso).toUtc().add(const Duration(hours: 7));
  return DateFormat('HH:mm').format(d);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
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
    // Confirm it is really the employee holding the phone (Face ID / fingerprint / passcode).
    try {
      if (await _auth.isDeviceSupported()) {
        final ok = await _auth.authenticate(localizedReason: 'ยืนยันตัวตนเพื่อลงเวลา');
        if (!ok) return;
      }
    } catch (_) { return; }
    setState(() => _busy = true);
    try {
      await Api.punch(type);
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(type == 'check-in' ? 'ลงเวลาเข้างานแล้ว' : 'ลงเวลาออกงานแล้ว')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    await Api.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return Scaffold(body: Center(child: _error == null ? const CircularProgressIndicator() : Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_error!), const SizedBox(height: 12), FilledButton(onPressed: _load, child: const Text('ลองใหม่')),
      ])));
    }
    final emp = d['employee'] as Map;
    final punch = d['punch'] as Map?;
    final shift = d['shift'] as Map;
    final sum = d['summary'] as Map;
    final news = (d['news'] as List).cast<Map>();
    final checkedIn = punch != null;
    final checkedOut = punch?['checkOut'] != null;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 56, 16, 24), children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('สวัสดี ${emp['firstName']}', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              Text('${emp['position']} · ${emp['branch']}', style: const TextStyle(color: Colors.black54)),
            ])),
            IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
          ]),
          const SizedBox(height: 16),
          Card(
            color: brandInk,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('กะงาน ${shift['start']} – ${shift['end']}', style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 12),
                Row(children: [
                  _time('เข้างาน', hhmm(punch?['checkIn'] as String?)),
                  _time('ออกงาน', hhmm(punch?['checkOut'] as String?)),
                ]),
                const SizedBox(height: 16),
                if (!checkedOut)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: brandYellow, foregroundColor: brandInk),
                    onPressed: _busy ? null : () => _punch(checkedIn ? 'check-out' : 'check-in'),
                    icon: const Icon(Icons.fingerprint),
                    label: Text(checkedIn ? 'ลงเวลาออกงาน' : 'ลงเวลาเข้างาน'),
                  )
                else
                  const Text('ลงเวลาครบวันนี้แล้ว', style: TextStyle(color: brandYellow, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            _stat('มาทำงาน', '${sum['worked']}'), const SizedBox(width: 8),
            _stat('สาย', '${sum['late']}'), const SizedBox(width: 8),
            _stat('ลา', '${sum['leave']}'), const SizedBox(width: 8),
            _stat('ขาด', '${sum['absent']}'),
          ]),
          if (news.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text('ข่าวสารบริษัท', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            for (final n in news) Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${n['title']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('${n['body']}'),
                ]),
              )),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _time(String label, String value) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Colors.white54)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
      ]));

  Widget _stat(String label, String value) => Expanded(child: Card(child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(children: [
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
        ]),
      )));
}
