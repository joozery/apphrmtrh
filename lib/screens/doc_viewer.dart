import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/api.dart';
import '../core/theme.dart';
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
  bool _saving = false;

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

  /// Turns the rendered page into a PDF file (images inlined so the print renderer needs no session) and opens the share sheet.
  Future<void> _savePdf() async {
    final c = _c;
    if (c == null || _saving) return;
    setState(() => _saving = true);
    try {
      await c.runJavaScript(r'''
        window.__pdfReady = false;
        (async () => {
          for (const img of Array.from(document.images)) {
            try {
              const b = await (await fetch(img.src)).blob();
              img.src = await new Promise(r => { const f = new FileReader(); f.onload = () => r(f.result); f.readAsDataURL(b); });
            } catch (e) {}
          }
          const t = document.querySelector('.print-toolbar'); if (t) t.remove();
          window.__pdfReady = true;
        })();
      ''');
      for (var i = 0; i < 40; i++) {
        final ready = await c.runJavaScriptReturningResult('window.__pdfReady === true');
        if ('$ready' == 'true' || '$ready' == '1') break;
        await Future.delayed(const Duration(milliseconds: 250));
      }
      final raw = await c.runJavaScriptReturningResult("'<!DOCTYPE html>' + document.documentElement.outerHTML");
      var html = raw is String ? raw : '$raw';
      if (html.startsWith('"')) html = jsonDecode(html) as String;
      final origin = Uri.parse(await c.currentUrl() ?? apiBase).origin;
      html = html.replaceFirst('</head>', '<style>html{zoom:.72}</style></head>');
      // ignore: deprecated_member_use
      final bytes = await Printing.convertHtml(format: PdfPageFormat.a4, html: html, baseUrl: '$origin/');
      final dir = await getTemporaryDirectory();
      final name = widget.title.replaceAll(RegExp(r'[^\wก-๙ -]'), '').trim().replaceAll(' ', '-');
      final file = File('${dir.path}/${name.isEmpty ? 'document' : name}.pdf');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'application/pdf')]));
    } catch (e) {
      if (mounted) toast(context, 'สร้างไฟล์ PDF ไม่สำเร็จ');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: widget.title,
        child: _error != null
            ? Center(child: Text(_error!))
            : Column(children: [
                Expanded(child: Stack(children: [
                  if (_c != null) WebViewWidget(controller: _c!),
                  if (_loading) const Center(child: CircularProgressIndicator()),
                ])),
                SafeArea(top: false, child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                    onPressed: _loading || _saving ? null : _savePdf,
                    icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: brandInk)) : const Icon(Icons.download_rounded, size: 20),
                    label: Text(_saving ? 'กำลังสร้างไฟล์…' : 'ดาวน์โหลด PDF'),
                  ),
                )),
              ]),
      );
}
