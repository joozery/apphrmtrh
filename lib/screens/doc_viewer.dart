// ignore_for_file: deprecated_member_use, curly_braces_in_flow_control_structures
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
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final url = await Api.webLink(widget.path);
      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) async {
              // The web toolbar's Back / PDF buttons rely on browser history and a Capacitor plugin; the app has its own back arrow.
              await _c?.runJavaScript(r"""
                var t=document.querySelector('.print-toolbar'); if(t) t.style.setProperty('display','none','important');
                // Show the whole A4 sheet shrunk to the phone width. Changing the viewport meta after load is ignored by iOS WebView, so scale in JS.
                var st=document.createElement('style');
                st.textContent='html,body,.print-view,.print-preview{background:#fff!important;padding:0!important;margin:0!important;min-height:0!important;overflow-x:hidden!important}'
                  +'.print-sheet{position:relative!important;aspect-ratio:auto!important;overflow:hidden!important;max-width:none!important;width:100%!important;margin:0!important;box-shadow:none!important}'
                  +'.print-sheet>.a4,.print-sheet .a4{position:absolute!important;left:0!important;top:0!important;width:794px!important;box-sizing:border-box!important;max-width:none!important;margin:0!important;box-shadow:none!important;transform-origin:top left!important}';
                document.head.appendChild(st);
                (function(){
                  var wrap=document.querySelector('.print-sheet'), a4=document.querySelector('.print-sheet>.a4,.print-sheet .a4');
                  if(!wrap||!a4) return;
                  function fit(){
                    if(window.__noFit) return;
                    var s=(document.documentElement.clientWidth||window.innerWidth)/794;
                    a4.style.setProperty('transform','scale('+s+')','important');
                    wrap.style.setProperty('height',Math.ceil(a4.offsetHeight*s)+'px','important');
                  }
                  fit(); window.addEventListener('resize',fit);
                  if(window.ResizeObserver) new ResizeObserver(fit).observe(a4);
                  setTimeout(fit,300);
                })();
                document.head.appendChild(st);
              """);
              if (mounted) setState(() => _loading = false);
            },
          ),
        )
        ..loadRequest(Uri.parse(url));
      if (mounted) setState(() => _c = c);
    } on ApiException catch (e) {
      if (mounted)
        setState(() {
          _error = e.message;
          _loading = false;
        });
    }
  }

  /// Turns the rendered page into a PDF file (images inlined so the print renderer needs no session) and opens the share sheet.
  Future<void> _savePdf() async {
    final c = _c;
    if (c == null || _saving) return;
    setState(() => _saving = true);
    try {
      await _buildAndShare(c).timeout(const Duration(seconds: 60));
    } catch (e) {
      final msg = '$e'.replaceAll(RegExp(r'\s+'), ' ');
      if (mounted)
        toast(
          context,
          'สร้างไฟล์ PDF ไม่สำเร็จ (${msg.length > 70 ? msg.substring(0, 70) : msg})',
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _buildAndShare(WebViewController c) async {
    await c.runJavaScript("window.__android = ${Platform.isAndroid};");
    await c.runJavaScript(r'''
        window.__pdfReady = false;
        (async () => {
          for (const img of Array.from(document.images)) {
            try {
              const ac = new AbortController(); setTimeout(() => ac.abort(), 8000);
              const b = await (await fetch(img.src, { signal: ac.signal })).blob();
              img.src = await new Promise(r => { const f = new FileReader(); f.onload = () => r(f.result); f.readAsDataURL(b); });
            } catch (e) {}
          }
          const t = document.querySelector('.print-toolbar'); if (t) t.remove();
          // Stop the on-screen fit-to-phone scaling and drop its inline styles so the A4 layout below applies.
          window.__noFit = true;
          document.querySelectorAll('.print-sheet, .print-sheet .a4').forEach(e => { e.style.removeProperty('transform'); e.style.removeProperty('height'); });
          // Undo the on-screen fit-to-phone scaling so the sheet lays out as a real A4 page (210mm wide).
          const st = document.createElement('style');
          st.textContent = '@page{size:A4;margin:0} html,body,.print-view,.print-preview{background:#fff!important;padding:0!important;margin:0!important;min-height:0!important}'
            + '.print-sheet{height:auto!important;aspect-ratio:auto!important;box-shadow:none!important;overflow:visible!important;max-width:none!important;margin:0!important;--fit:1!important}'
            + (window.__android ? '.a4{padding:14mm 14mm!important}' : '')
            + '.print-sheet>.a4,.print-sheet .a4{position:static!important;transform:none!important;width:793.7px!important;box-sizing:border-box!important;min-height:0!important;max-width:none!important;margin:0!important;box-shadow:none!important}';
          document.head.appendChild(st);
          document.querySelectorAll('nextjs-portal').forEach(n => n.remove());
          const a4 = document.querySelector('.a4'); window.__docH = a4 ? a4.getBoundingClientRect().height : 0; st.textContent = st.textContent.replace('width:793.7px', 'width:100%');
          window.__pdfReady = true;
        })();
      ''');
    for (var i = 0; i < 40; i++) {
      final ready = await c.runJavaScriptReturningResult(
        'window.__pdfReady === true',
      );
      if ('$ready' == 'true' || '$ready' == '1') break;
      await Future.delayed(const Duration(milliseconds: 250));
    }
    final raw = await c.runJavaScriptReturningResult(
      "'<!DOCTYPE html>' + document.documentElement.outerHTML",
    );
    var html = raw is String ? raw : '$raw';
    if (html.startsWith('"')) html = jsonDecode(html) as String;
    final origin = Uri.parse(await c.currentUrl() ?? apiBase).origin;
    // The print renderer lays pages out 1px = 1pt, so a page as wide as the 210mm sheet (793.7pt) shows the document at its natural size.
    // Content fills the page width (layout width follows the page); page height is A4's (1122.5), or taller for a long document, so it stays on one page.
    final h =
        double.tryParse(
          '${await c.runJavaScriptReturningResult('window.__docH || 0')}',
        ) ??
        0;
    // Android's print engine lays out at 96dpi on a real A4 page (794px wide), so use true A4 there; the page grows only if the document is taller.
    final format = Platform.isAndroid
        ? PdfPageFormat(
            595.28,
            h * 0.75 + 24 > 841.89 ? h * 0.75 + 24 : 841.89,
            marginAll: 0,
          )
        : PdfPageFormat(
            793.7,
            h * 0.8 + 40 > 1122.5 ? h * 0.8 + 40 : 1122.5,
            marginAll: 0,
          );
    final bytes = await Printing.convertHtml(
      format: format,
      html: html,
      baseUrl: '$origin/',
    );
    final dir = await getTemporaryDirectory();
    final name = widget.title
        .replaceAll(RegExp(r'[^\wก-๙ -]'), '')
        .trim()
        .replaceAll(' ', '-');
    final file = File('${dir.path}/${name.isEmpty ? 'document' : name}.pdf');
    await file.writeAsBytes(bytes);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'application/pdf')]),
    );
  }

  @override
  Widget build(BuildContext context) => SubPage(
    title: widget.title,
    child: _error != null
        ? Center(child: Text(_error!))
        : Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    if (_c != null) WebViewWidget(controller: _c!),
                    if (_loading)
                      const Center(child: CircularProgressIndicator()),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    onPressed: _loading || _saving ? null : _savePdf,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: brandInk,
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 20),
                    label: Text(_saving ? 'กำลังสร้างไฟล์…' : 'ดาวน์โหลด PDF'),
                  ),
                ),
              ),
            ],
          ),
  );
}
