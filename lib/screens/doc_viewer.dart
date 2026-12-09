import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/api.dart';
import '../core/ui.dart';

/// Opens a printable document (payslip / certificate) rendered by the web app, using a 5-minute link.
class DocViewer extends StatefulWidget {
  const DocViewer({super.key, required this.title, required this.path});
  final String title, path;
  @override
  State<DocViewer> createState() => _DocViewerState();
}

class _DocViewerState extends State<DocViewer> {
  WebViewController? _c;
  String? _error;
  bool _loading = true;

  @override
  void initState() { super.initState(); _open(); }

  Future<void> _open() async {
    try {
      final url = await Api.webLink(widget.path);
      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(onPageFinished: (_) async {
          // The web toolbar's Back / PDF buttons rely on browser history and a Capacitor plugin; the app has its own back arrow.
          await _c?.runJavaScript("var t=document.querySelector('.print-toolbar'); if(t) t.style.setProperty('display','none','important');");
          if (mounted) setState(() => _loading = false);
        }))
        ..loadRequest(Uri.parse(url));
      if (mounted) setState(() => _c = c);
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: widget.title,
        child: _error != null
            ? Center(child: Text(_error!))
            : Stack(children: [
                if (_c != null) WebViewWidget(controller: _c!),
                if (_loading) const Center(child: CircularProgressIndicator()),
              ]),
      );
}
