import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/toast.dart';
import '../../widgets/ui_helpers.dart';
import '../state/app_state.dart';
import 'product_form_sheet.dart';
import 'sheet_frame.dart';

Future<void> showProductDetails(BuildContext context, String id) =>
    showAppSheet<void>(context, title: 'معلومات المادة', builder: (_) => _Details(id: id));

class _Details extends StatelessWidget {
  const _Details({required this.id});
  final String id;

  Widget _row(String title, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: ts(13, w: 700)),
              Text(value, style: ts(11, color: C.muted)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final matches = s.products.where((x) => x.id == id);
    if (matches.isEmpty) return const SizedBox.shrink();
    final p = matches.first;
    final cat = s.categoryName(p.categoryId);
    String cur(double v, String c) => c == 'SYP' ? sypText(v) : money(v);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (p.imageFile != null)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          constraints: const BoxConstraints(maxHeight: 210),
          decoration: BoxDecoration(color: const Color(0xFFF1F5F2), borderRadius: BorderRadius.circular(16)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(File(s.images.pathOf(p.imageFile!)), fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox(height: 80)),
          ),
        )
      else
        Container(
          width: 76,
          height: 76,
          margin: const EdgeInsets.only(bottom: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: const Color(0xFFF0F5F2), borderRadius: BorderRadius.circular(14)),
          child: const Text('📦', style: TextStyle(fontSize: 32)),
        ),
      CardBox(
        title: p.name,
        child: Column(children: [
          _row('الصنف', cat.isEmpty ? 'بدون صنف' : cat),
          const Divider(height: 1, color: C.line),
          _row('سعر الجملة', cur(p.wholesaleValue, p.wholesaleCurrency)),
          const Divider(height: 1, color: C.line),
          _row('الربح المضاف', cur(p.profitValue, p.profitCurrency)),
          const Divider(height: 1, color: C.line),
          _row('سعر المبيع', '${money(p.saleUsd)}${s.rate != 0 ? ' • ${sypText(p.saleUsd * s.rate)}' : ''}'),
        ]),
      ),
      Row(children: [
        Expanded(
          child: AppButton(
            label: '✏️ تعديل المادة',
            full: true,
            onTap: () {
              final nav = Navigator.of(context);
              final ctx = nav.context;
              nav.pop();
              showProductForm(ctx, p);
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AppButton(
            label: '🗑️ حذف المادة',
            kind: BtnKind.danger,
            full: true,
            onTap: () async {
              if (!await confirmDialog(context, 'هل تريد حذف هذه المادة؟')) return;
              final ok = await runGuarded(() => context.read<AppState>().deleteProduct(p.id));
              if (ok && context.mounted) {
                Navigator.of(context).pop();
                toast('تم حذف المادة');
              }
            },
          ),
        ),
      ]),
    ]);
  }
}
