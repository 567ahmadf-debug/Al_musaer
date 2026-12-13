import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../invoice/invoice_exporter.dart';
import '../../widgets/common.dart';
import '../../widgets/toast.dart';
import 'sheet_frame.dart';

enum ShareKind { image, pdf }

/// خيارات المشاركة/الحفظ بعد تجهيز الفاتورة
Future<void> showShareSheet(
  BuildContext context, {
  required InvoiceExporter exporter,
  required ShareKind kind,
  required Uint8List bytes,
  required bool isSale,
}) {
  final isImg = kind == ShareKind.image;
  final fileName = isSale
      ? (isImg ? 'فاتورة-المسعر.png' : 'فاتورة-المسعر.pdf')
      : (isImg ? 'قائمة-نواقص-المسعر.png' : 'قائمة-نواقص-المسعر.pdf');
  final text = isSale ? 'فاتورة بيع - تم إعدادها بواسطة تطبيق المسعّر' : 'قائمة نواقص المحل - تم إعدادها بواسطة تطبيق المسعّر';
  final mime = isImg ? 'image/png' : 'application/pdf';

  return showAppSheet<void>(
    context,
    title: isImg ? 'تم تجهيز صورة الفاتورة' : 'تم تجهيز ملف PDF للفاتورة',
    builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('كيف بتحب تشارك الفاتورة؟', textAlign: TextAlign.center, style: ts(13, color: C.muted)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: AppButton(
            label: 'مشاركة (واتساب)',
            full: true,
            onTap: () async {
              try {
                await exporter.share(bytes, fileName: fileName, mime: mime, text: text);
              } catch (_) {
                toast('تعذرت المشاركة');
              }
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AppButton(
            label: 'حفظ على الجهاز',
            kind: BtnKind.soft,
            full: true,
            onTap: () async {
              try {
                final ok = await exporter.saveToDevice(bytes, fileName: fileName, dialogTitle: 'حفظ الفاتورة');
                if (ok) {
                  toast('تم الحفظ على الجهاز');
                  if (ctx.mounted) Navigator.of(ctx).pop();
                }
              } catch (_) {
                toast('تعذر الحفظ. تأكد من توفر مساحة كافية');
              }
            },
          ),
        ),
      ]),
      if (!isImg) ...[
        const SizedBox(height: 10),
        AppButton(
          label: '🖨️ طباعة',
          kind: BtnKind.plain,
          full: true,
          onTap: () async {
            try {
              await exporter.printPdf(bytes, fileName);
            } catch (_) {
              toast('تعذرت الطباعة');
            }
          },
        ),
      ],
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text('يمكنك إرسالها عبر واتساب (اختره من قائمة المشاركة) أو حفظها في جهازك.',
            textAlign: TextAlign.center, style: ts(11, color: C.muted)),
      ),
    ]),
  );
}
