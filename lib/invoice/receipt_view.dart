import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'receipt_data.dart';

/// ويدجت الفاتورة التي تُلتقط كصورة (تطابق تنسيق الفاتورة في HTML)
class ReceiptView extends StatelessWidget {
  const ReceiptView({super.key, required this.data, required this.lines, this.showHead = true, this.showFoot = true});
  final ReceiptData data;
  final List<ReceiptLine> lines;
  final bool showHead;
  final bool showFoot;

  static const _border = Color(0xFFDCE7E0);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(border: Border.all(color: _border), borderRadius: BorderRadius.circular(14)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showHead) ...[
              Container(
                padding: const EdgeInsets.only(bottom: 14),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.green, width: 2))),
                child: Column(children: [
                  Text(data.title, textAlign: TextAlign.center, style: ts(25, w: 700, color: C.green)),
                  for (final s in data.subtitles)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(s, textAlign: TextAlign.center, style: ts(13, color: C.muted)),
                    ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: '${data.partyLabel} ', style: ts(15, w: 700, color: const Color(0xFF18352C))),
                  TextSpan(text: data.party, style: ts(15, color: const Color(0xFF18352C))),
                ])),
              ),
            ],
            for (final l in lines) l.isHeader ? _header(l) : _row(l),
            if (showFoot && data.totalValue != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(data.totalLabel ?? '', style: ts(17, w: 800, color: const Color(0xFF18352C))),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(data.totalValue!, style: ts(17, w: 800, color: const Color(0xFF18352C))),
                  ),
                ]),
              ),
            if (showFoot)
              Container(
                margin: const EdgeInsets.only(top: 22),
                padding: const EdgeInsets.only(top: 14),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE3EBE6)))),
                child: Column(children: [
                  Text(data.footTitle, textAlign: TextAlign.center, style: ts(17, w: 700, color: C.green)),
                  Text(data.footText,
                      textAlign: TextAlign.center, style: ts(13, color: const Color(0xFF596B63), height: 1.9)),
                ]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(ReceiptLine l) => Container(
        margin: const EdgeInsets.only(top: 18, bottom: 7),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFEAF4EF), borderRadius: BorderRadius.circular(7)),
        child: Text(l.a, style: ts(15, w: 700, color: C.deep)),
      );

  Widget _row(ReceiptLine l) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(l.a, style: ts(15, color: const Color(0xFF18352C)))),
          const SizedBox(width: 8),
          l.ltr
              ? Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(l.b, style: ts(15, w: 700, color: const Color(0xFF18352C))))
              : Text(l.b, style: ts(15, w: 700, color: const Color(0xFF18352C))),
        ]),
      );
}
