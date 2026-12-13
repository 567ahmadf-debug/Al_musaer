import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'receipt_data.dart';
import 'receipt_view.dart';

/// توليد صورة/‏PDF للفاتورة ومشاركتها وحفظها.
/// الفاتورة تُرسم بويدجت Flutter (فيصحّ تشكيل الحروف العربية) ثم تُلتقط كصورة؛
/// ملف PDF يضع هذه الصور في صفحات A4.
class InvoiceExporter {
  final ScreenshotController _shot = ScreenshotController();
  static const double _width = 720;

  Widget _wrap(BuildContext context, Widget child) => InheritedTheme.captureAll(
        context,
        MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
          child: Directionality(textDirection: TextDirection.rtl, child: Material(color: Colors.white, child: child)),
        ),
      );

  Future<Uint8List> _capture(BuildContext context, Widget w) {
    return _shot.captureFromLongWidget(
      _wrap(context, w),
      pixelRatio: 2.5,
      delay: const Duration(milliseconds: 120),
      context: context,
      constraints: const BoxConstraints(minWidth: _width, maxWidth: _width),
    );
  }

  /// صورة واحدة بكامل الفاتورة
  Future<Uint8List> renderImage(BuildContext context, ReceiptData d) =>
      _capture(context, ReceiptView(data: d, lines: d.lines));

  /// PDF بصفحات A4 (كل صفحة صورة لجزء من الفاتورة دون قطع الأسطر)
  Future<Uint8List> renderPdf(BuildContext context, ReceiptData d) async {
    final pages = paginate(d.lines);
    final doc = pw.Document(title: d.title);
    for (var i = 0; i < pages.length; i++) {
      final png = await _capture(
        context,
        ReceiptView(data: d, lines: pages[i], showHead: i == 0, showFoot: i == pages.length - 1),
      );
      final img = pw.MemoryImage(png);
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => pw.Align(alignment: pw.Alignment.topCenter, child: pw.Image(img, fit: pw.BoxFit.contain)),
      ));
    }
    return Uint8List.fromList(await doc.save());
  }

  Future<void> share(Uint8List bytes, {required String fileName, required String mime, required String text}) async {
    final dir = await getTemporaryDirectory();
    final f = File(p.join(dir.path, fileName));
    await f.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(f.path, mimeType: mime)], text: text, subject: 'فاتورة المسعّر');
  }

  /// يفتح نافذة حفظ النظام (لا تحتاج صلاحيات تخزين). يرجع true عند الحفظ.
  Future<bool> saveToDevice(Uint8List bytes, {required String fileName, required String dialogTitle}) async {
    final path = await FilePicker.platform.saveFile(dialogTitle: dialogTitle, fileName: fileName, bytes: bytes);
    return path != null;
  }

  Future<void> printPdf(Uint8List pdfBytes, String name) async {
    await Printing.layoutPdf(onLayout: (_) async => pdfBytes, name: name);
  }
}
