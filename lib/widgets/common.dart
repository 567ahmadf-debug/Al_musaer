import 'package:flutter/material.dart';
import '../core/nav.dart';
import '../core/theme.dart';

enum BtnKind { primary, soft, plain, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.kind = BtnKind.primary,
    this.full = false,
    this.fontSize = 13,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.radius = 14,
  });
  final String label;
  final VoidCallback? onTap;
  final BtnKind kind;
  final bool full;
  final double fontSize;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    BorderSide side = BorderSide.none;
    switch (kind) {
      case BtnKind.primary:
        bg = C.green;
        fg = Colors.white;
        break;
      case BtnKind.soft:
        bg = C.green2;
        fg = C.green;
        break;
      case BtnKind.plain:
        bg = Colors.white;
        fg = C.ink;
        side = const BorderSide(color: C.line);
        break;
      case BtnKind.danger:
        bg = const Color(0xFFFFF0EF);
        fg = C.red;
        break;
    }
    final btn = Material(
      color: bg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: side),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Text(label, textAlign: TextAlign.center, style: ts(fontSize, w: 900, color: fg)),
        ),
      ),
    );
    return full ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

class CardBox extends StatelessWidget {
  const CardBox({super.key, this.title, required this.child, this.margin = const EdgeInsets.only(bottom: 13)});
  final String? title;
  final Widget child;
  final EdgeInsets margin;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: margin,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: C.line),
          borderRadius: BorderRadius.circular(18),
          boxShadow: kShadow,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(title!, style: ts(15, w: 700))),
          child,
        ]),
      );
}

class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child, this.bottom = 12});
  final String label;
  final Widget child;
  final double bottom;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: ts(12, w: 900, color: const Color(0xFF566861))),
          const SizedBox(height: 6),
          child,
        ]),
      );
}

InputDecoration appInput({String? hint, EdgeInsets pad = const EdgeInsets.all(12), double radius = 12}) {
  OutlineInputBorder b(Color c) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: BorderSide(color: c));
  return InputDecoration(
    isDense: true,
    hintText: hint,
    hintStyle: ts(14, color: const Color(0xFFA2AFAA)),
    filled: true,
    fillColor: const Color(0xFFFBFCFB),
    contentPadding: pad,
    border: b(C.line),
    enabledBorder: b(C.line),
    disabledBorder: b(C.line),
    focusedBorder: b(C.green),
  );
}

/// مفتاح تبديل من خيارين أو أكثر (مثل .toggle في CSS)
class Seg extends StatelessWidget {
  const Seg({super.key, required this.options, required this.value, required this.onChanged});
  final List<(String, String)> options; // (القيمة، النص)
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: const Color(0xFFEDF3EF), borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final o in options)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: GestureDetector(
                onTap: () => onChanged(o.$1),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: value == o.$1 ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: value == o.$1
                        ? const [BoxShadow(color: Color(0x12183A2C), blurRadius: 7, offset: Offset(0, 2))]
                        : null,
                  ),
                  child: Text(o.$2, style: ts(12, w: 900, color: value == o.$1 ? C.green : C.muted)),
                ),
              ),
            ),
        ]),
      );
}

class DashedBox extends StatelessWidget {
  const DashedBox({super.key, required this.child, this.radius = 18});
  final Widget child;
  final double radius;
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _DashPainter(radius), child: child);
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.radius);
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final paint = Paint()
      ..color = const Color(0xFFCFDCD5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
        d += 7;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter old) => false;
}

class EmptyBox extends StatelessWidget {
  const EmptyBox({super.key, required this.title, required this.text});
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) => DashedBox(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: ts(15, w: 700)),
            const SizedBox(height: 4),
            Text(text, textAlign: TextAlign.center, style: ts(13, color: C.muted)),
          ]),
        ),
      );
}

Future<bool> confirmDialog(BuildContext context, String message, {String ok = 'تأكيد'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      content: Text(message, style: ts(14, w: 600)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: ts(13, w: 800, color: C.muted))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ok, style: ts(13, w: 800, color: C.green))),
      ],
    ),
  );
  return r ?? false;
}

/// نافذة انتظار أثناء العمليات الطويلة (توليد الصور/النسخ الاحتياطي)
Future<T> withBusy<T>(String label, Future<T> Function() task) async {
  final ctx = navigatorKey.currentContext;
  if (ctx != null) {
    showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: C.green)),
              const SizedBox(width: 16),
              Flexible(child: Text(label, style: ts(14, w: 700))),
            ]),
          ),
        ),
      ),
    );
  }
  try {
    return await task();
  } finally {
    if (ctx != null) navigatorKey.currentState?.pop();
  }
}
