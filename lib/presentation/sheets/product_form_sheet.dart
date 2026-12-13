import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/product.dart';
import '../../widgets/common.dart';
import '../../widgets/toast.dart';
import '../../widgets/ui_helpers.dart';
import '../state/app_state.dart';
import 'sheet_frame.dart';

Future<void> showProductForm(BuildContext context, [Product? product]) => showAppSheet<void>(
      context,
      title: product == null ? 'إضافة مادة جديدة' : 'تعديل المادة',
      builder: (_) => ProductFormSheet(product: product),
    );

class ProductFormSheet extends StatefulWidget {
  const ProductFormSheet({super.key, this.product});
  final Product? product;
  @override
  State<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<ProductFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _wholesale;
  late final TextEditingController _profit;
  String _wholeCur = 'USD';
  String _profitCur = 'USD';
  String? _pendingImage; // مسار الصورة المختارة حديثاً
  bool _removeImage = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _category = TextEditingController(text: p == null ? '' : s.categoryName(p.categoryId));
    _wholesale = TextEditingController(text: p == null ? '' : plain(p.wholesaleValue));
    _profit = TextEditingController(text: p == null ? '' : plain(p.profitValue));
    _wholeCur = p?.wholesaleCurrency ?? 'USD';
    _profitCur = p?.profitCurrency ?? 'USD';
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _wholesale.dispose();
    _profit.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (x == null) return;
      if (await x.length() > 3 * 1024 * 1024) {
        toast('حجم الصورة كبير، اختر صورة أقل من 3 ميغابايت');
        return;
      }
      setState(() {
        _pendingImage = x.path;
        _removeImage = false;
      });
    } catch (_) {
      toast('تعذر فتح معرض الصور');
    }
  }

  Future<void> _save() async {
    final s = context.read<AppState>();
    final name = _name.text.trim();
    if (name.isEmpty) {
      toast('اكتب اسم المادة أولاً');
      return;
    }
    final editingId = widget.product?.id;
    final dup = s.products.any((p) => p.name.trim().toLowerCase() == name.toLowerCase() && p.id != editingId);
    if (dup && !await confirmDialog(context, 'توجد مادة بالاسم نفسه. هل تريد حفظ مادة أخرى؟')) return;
    if ((_wholeCur == 'SYP' || _profitCur == 'SYP') && s.rate == 0) {
      toast('أدخل سعر صرف الدولار أولاً');
      return;
    }
    setState(() => _saving = true);
    final ok = await runGuarded(() => s.saveProduct(
          editingId: editingId,
          name: name,
          categoryName: _category.text,
          wholesale: n(_wholesale.text),
          wholesaleCur: _wholeCur,
          profit: n(_profit.text),
          profitCur: _profitCur,
          newImagePath: _pendingImage,
          removeImage: _removeImage,
        ));
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      toast(editingId != null ? 'تم تعديل المادة' : 'تمت إضافة المادة');
    } else {
      setState(() => _saving = false);
    }
  }

  Widget _preview(AppState s) {
    final p = widget.product;
    if (_pendingImage != null) {
      return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.file(File(_pendingImage!), width: 88, height: 88, fit: BoxFit.cover));
    }
    if (p?.imageFile != null && !_removeImage) {
      return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.file(File(s.images.pathOf(p!.imageFile!)), width: 88, height: 88, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox()));
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final w = n(_wholesale.text), pr = n(_profit.text);
    final usd = s.pricing.saleUsd(w, _wholeCur, pr, _profitCur);
    final nameQ = _name.text.trim().toLowerCase();
    final nameMatches = nameQ.isEmpty
        ? <Product>[]
        : s.products.where((p) => p.name.toLowerCase().contains(nameQ) && p.id != widget.product?.id).take(5).toList();
    final catQ = _category.text.trim().toLowerCase();
    final catMatches =
        catQ.isEmpty ? [] : s.categories.where((c) => c.name.toLowerCase().contains(catQ)).take(5).toList();
    final hasImage = _pendingImage != null || (widget.product?.imageFile != null && !_removeImage);

    String cur(double v, String c) => c == 'USD' ? money(v) : sypText(v);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LabeledField(
        label: 'اسم المادة',
        child: Column(children: [
          TextField(
            controller: _name,
            style: ts(14),
            decoration: appInput(hint: 'مثلاً: زيت نباتي'),
            onChanged: (_) => setState(() {}),
          ),
          if (nameMatches.isNotEmpty)
            _suggestBox([
              for (final p in nameMatches)
                _suggestItem('↳ ${p.name}  — مادة موجودة', () {
                  setState(() {
                    _name.text = p.name;
                    _category.text = s.categoryName(p.categoryId);
                  });
                }),
            ]),
        ]),
      ),
      LabeledField(
        label: 'صورة المادة (اختياري)',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            AppButton(label: hasImage ? 'تغيير الصورة' : 'اختيار صورة من الهاتف', kind: BtnKind.plain, onTap: _pickImage),
            if (hasImage) ...[
              const SizedBox(width: 8),
              AppButton(
                  label: 'إزالة',
                  kind: BtnKind.danger,
                  onTap: () => setState(() {
                        _pendingImage = null;
                        _removeImage = true;
                      })),
            ],
          ]),
          Padding(padding: const EdgeInsets.only(top: 8), child: _preview(s)),
        ]),
      ),
      LabeledField(
        label: 'الصنف',
        child: Column(children: [
          TextField(
            controller: _category,
            style: ts(14),
            decoration: appInput(hint: 'اكتب اسم الصنف أو اختره'),
            onChanged: (_) => setState(() {}),
          ),
          if (catMatches.isNotEmpty)
            _suggestBox([
              for (final c in catMatches)
                _suggestItem(c.name, () => setState(() => _category.text = c.name)),
            ]),
        ]),
      ),
      CardBox(
        title: 'سعر الجملة',
        child: Row(children: [
          Expanded(child: _numField(_wholesale, 'أدخل السعر')),
          const SizedBox(width: 7),
          Seg(options: const [('USD', 'دولار'), ('SYP', 'سوري')], value: _wholeCur, onChanged: (v) => setState(() => _wholeCur = v)),
        ]),
      ),
      CardBox(
        title: 'المربح الذي تريد إضافته',
        child: Column(children: [
          Row(children: [
            Expanded(child: _numField(_profit, 'أدخل قيمة الربح')),
            const SizedBox(width: 7),
            Seg(options: const [('USD', 'دولار'), ('SYP', 'سوري')], value: _profitCur, onChanged: (v) => setState(() => _profitCur = v)),
          ]),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(color: const Color(0xFFF0F7F3), borderRadius: BorderRadius.circular(12)),
            child: Text(
              (_wholesale.text.isEmpty && _profit.text.isEmpty)
                  ? 'أدخل سعر الجملة والمربح، وسيحسب التطبيق سعر المبيع تلقائياً.'
                  : 'الجملة: ${cur(w, _wholeCur)}  +  المربح: ${cur(pr, _profitCur)} = سعر المبيع النهائي',
              style: ts(12, color: const Color(0xFF3D6557), height: 1.8),
            ),
          ),
        ]),
      ),
      CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('سعر المبيع النهائي', style: ts(14, w: 700)),
            Directionality(
                textDirection: TextDirection.ltr,
                child: Text((_wholesale.text.isEmpty && _profit.text.isEmpty) ? '—' : money(usd),
                    style: ts(18, w: 700, color: C.green))),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(s.rate != 0 ? sypText(usd * s.rate) : 'أدخل سعر الصرف لعرض القيمة السورية',
                style: ts(12, color: C.muted)),
          ),
        ]),
      ),
      AppButton(label: _saving ? 'جارٍ الحفظ...' : 'حفظ المادة', full: true, onTap: _saving ? null : _save),
    ]);
  }

  Widget _numField(TextEditingController c, String hint) => TextField(
        controller: c,
        style: ts(14),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        decoration: appInput(hint: hint),
        onChanged: (_) => setState(() {}),
      );

  Widget _suggestBox(List<Widget> children) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: const Color(0xFFF6FAF8),
          border: Border.all(color: C.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(children: children),
      );

  Widget _suggestItem(String text, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          alignment: AlignmentDirectional.centerStart,
          child: Text(text, style: ts(12)),
        ),
      );
}
