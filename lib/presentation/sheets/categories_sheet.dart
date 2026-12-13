import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/toast.dart';
import '../../widgets/ui_helpers.dart';
import '../state/app_state.dart';
import 'sheet_frame.dart';

Future<void> showCategoriesSheet(BuildContext context) =>
    showAppSheet<void>(context, title: 'الأصناف', builder: (_) => const _Categories());

class _Categories extends StatefulWidget {
  const _Categories();
  @override
  State<_Categories> createState() => _CategoriesState();
}

class _CategoriesState extends State<_Categories> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final nm = _name.text.trim();
    if (nm.isEmpty) {
      toast('اكتب اسم الصنف');
      return;
    }
    final ok = await runGuarded(() => context.read<AppState>().addCategory(nm));
    if (ok) {
      _name.clear();
      toast('تمت إضافة الصنف');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LabeledField(
        label: 'اسم الصنف الجديد',
        child: TextField(controller: _name, style: ts(14), decoration: appInput(hint: 'مثلاً: مواد غذائية')),
      ),
      AppButton(label: 'إضافة الصنف', full: true, onTap: _add),
      const SizedBox(height: 14),
      if (s.categories.isEmpty)
        Text('لا توجد أصناف بعد.', style: ts(14, color: C.muted))
      else
        for (final c in s.categories)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.name, style: ts(13, w: 700)),
                  Text('${s.productCount(c.id)} مادة', style: ts(11, color: C.muted)),
                ]),
              ),
              AppButton(
                label: 'حذف',
                kind: BtnKind.danger,
                onTap: () async {
                  if (!await confirmDialog(context, 'حذف الصنف؟ ستبقى المواد دون صنف.')) return;
                  await runGuarded(() => context.read<AppState>().removeCategory(c.id));
                },
              ),
            ]),
          ),
    ]);
  }
}
