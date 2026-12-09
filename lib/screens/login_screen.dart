import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'manager_shell.dart';
import 'shell.dart';

const _devCode = String.fromEnvironment('DEV_CODE');
const _devPass = String.fromEnvironment('DEV_PASS');

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  bool _manager = const bool.fromEnvironment('DEV_MANAGER');
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_devCode.isNotEmpty) {
      _code.text = _devCode;
      _password.text = _devPass;
      WidgetsBinding.instance.addPostFrameCallback((_) => _submit());
    }
  }

  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; });
    try {
      if (_manager) {
        await Api.loginManager(_code.text.trim(), _password.text);
      } else {
        await Api.login(_code.text, _password.text);
        refreshUnread();
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => _manager ? const ManagerShell() : const Shell()));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _tab(String label, bool on) => Expanded(
        child: GestureDetector(
          onTap: () => setState(() { _manager = label != 'พนักงาน'; _error = null; _code.clear(); _password.clear(); }),
          child: Container(
            height: 38, alignment: Alignment.center,
            decoration: BoxDecoration(color: on ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(9), boxShadow: on ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1))] : null),
            child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: on ? brandInk : mutedText)),
          ),
        ),
      );

  Widget _label(String t) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(color: surface, gradient: RadialGradient(center: Alignment.topLeft, radius: 1.3, colors: [Color(0xFFFFF1A8), Color(0x00FFF1A8)], stops: [0, 0.62])),
          child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 40, offset: Offset(0, 12))]),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Align(alignment: Alignment.centerLeft, child: WooBrand(height: 36)),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 175,
                      child: Stack(fit: StackFit.expand, children: [
                        Image.asset('assets/img/tyre-space-team.webp', fit: BoxFit.cover, alignment: const Alignment(0, -0.2)),
                        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xB3000000), Color(0x00000000)]))),
                        const Positioned(left: 14, bottom: 13, child: Text('พื้นที่ทำงานของทีมบน Work HR', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text('เข้าสู่ระบบ', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.2)),
                  const SizedBox(height: 9),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: const Color(0xFFF2F2EE), borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [_tab('พนักงาน', !_manager), _tab('HR / ผู้บริหาร', _manager)]),
                  ),
                  const SizedBox(height: 10),
                  Text(_manager ? 'ใช้บัญชีเดียวกับ HR Dashboard' : 'ใช้รหัสพนักงานและรหัสผ่านที่ฝ่ายบุคคลให้ไว้', style: const TextStyle(color: mutedText)),
                  const SizedBox(height: 20),
                  _label(_manager ? 'ชื่อผู้ใช้' : 'รหัสพนักงาน'),
                  TextField(controller: _code, textCapitalization: _manager ? TextCapitalization.none : TextCapitalization.characters, autocorrect: false, decoration: InputDecoration(hintText: _manager ? null : 'เช่น EMP001')),
                  const SizedBox(height: 14),
                  _label('รหัสผ่าน'),
                  TextField(
                    controller: _password,
                    obscureText: _hide,
                    onSubmitted: (_) => _busy ? null : _submit(),
                    decoration: InputDecoration(suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20), onPressed: () => setState(() => _hide = !_hide))),
                  ),
                  if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Color(0xFFA32B39), fontSize: 13))),
                  const SizedBox(height: 18),
                  FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'กำลังเข้าสู่ระบบ…' : 'เข้าสู่ระบบ')),
                ]),
              )),
            ),
          ),
        ),
      ));
}
