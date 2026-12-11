import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/api.dart';
import '../core/ui.dart';

/// Opens an attachment an employee uploaded (leave medical certificate or a task photo) for HR / executives.
/// Photos open in a zoomable viewer; a PDF is downloaded and handed to the share sheet (open in another app / save).
Future<void> openAttachment(BuildContext context, {required String kind, required String id, int n = 0, String doc = ''}) async {
  try {
    final f = await Api.managerFileLink(kind, id, n, doc);
    final url = f['url'] as String, type = f['type'] as String, name = f['name'] as String;
    if (!context.mounted) return;
    if (type.startsWith('image/')) {
      await showDialog<void>(
        context: context,
        builder: (c) => Dialog(
          insetPadding: const EdgeInsets.all(12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
              child: Row(children: [
                Expanded(child: Text(name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close)),
              ]),
            ),
            Flexible(
              child: InteractiveViewer(
                maxScale: 5,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, p) => p == null ? child : const SizedBox(height: 200, child: Center(child: CircularProgressIndicator())),
                  errorBuilder: (_, _, _) => const Padding(padding: EdgeInsets.all(24), child: Text('เปิดรูปไม่สำเร็จ ลองใหม่อีกครั้ง')),
                ),
              ),
            ),
          ]),
        ),
      );
    } else {
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
      if (res.statusCode != 200) throw ApiException('ดาวน์โหลดไฟล์ไม่สำเร็จ', res.statusCode);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${name.replaceAll(RegExp(r'[^\w.\-ก-๙ ]'), '_')}');
      await file.writeAsBytes(res.bodyBytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: type)]));
    }
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.message);
  } catch (_) {
    if (context.mounted) toast(context, 'เปิดไฟล์ไม่สำเร็จ ตรวจสอบอินเทอร์เน็ตแล้วลองใหม่');
  }
}

/// A small tappable "📎 name" line for a list card.
Widget attachmentButton(BuildContext context, String label, {required String kind, required String id, int n = 0}) => Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32), tapTargetSize: MaterialTapTargetSize.shrinkWrap, alignment: Alignment.centerLeft),
        onPressed: () => openAttachment(context, kind: kind, id: id, n: n),
        icon: const Icon(Icons.attach_file, size: 16),
        label: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, decoration: TextDecoration.underline)),
      ),
    );
