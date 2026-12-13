import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/product_tile.dart';
import '../../widgets/toast.dart';
import '../state/app_state.dart';
import 'sheet_frame.dart';

Future<void> showPickerSheet(BuildContext context) {
  final s = context.read<AppState>();
  if (s.products.isEmpty) {
    toast('أضف مواد أولاً');
    return Future.value();
  }
  return showAppSheet<void>(context, title: 'اختر المواد', builder: (_) => const _Picker());
}

class _Picker extends StatefulWidget {
  const _Picker();
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  final _q = TextEditingController();
  final List<String> _selected = [];

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final q = _q.text.trim().toLowerCase();
    final list = s.products.where((p) => p.name.toLowerCase().contains(q)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: C.line), borderRadius: BorderRadius.circular(15)),
        child: TextField(
          controller: _q,
          style: ts(14),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: 'ابحث عن مادة...',
            hintStyle: ts(14, color: const Color(0xFFA2AFAA)),
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
            isDense: true,
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
      for (final p in list)
        ProductTile(
          product: p,
          subtitle: money(p.saleUsd),
          onTap: () => setState(() => _selected.contains(p.id) ? _selected.remove(p.id) : _selected.add(p.id)),
          trailing: Text(_selected.contains(p.id) ? '☑' : '＋', style: ts(18, w: 900)),
        ),
      AppButton(
        label: 'إضافة المواد المحددة',
        full: true,
        onTap: () {
          if (_selected.isEmpty) {
            toast('اختر مادة واحدة على الأقل');
            return;
          }
          context.read<AppState>().addPicked(List.of(_selected));
          Navigator.of(context).pop();
          toast('تمت إضافة المواد');
        },
      ),
    ]);
  }
}
