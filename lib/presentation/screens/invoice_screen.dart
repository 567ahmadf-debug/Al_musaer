import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../invoice/invoice_exporter.dart';
import '../../invoice/receipt_data.dart';
import '../../models/invoice.dart';
import '../../widgets/common.dart';
import '../../widgets/toast.dart';
import '../sheets/picker_sheet.dart';
import '../sheets/share_sheet.dart';
import '../state/app_state.dart';
import 'app_header.dart';

/// حقل رقمي يُثبَّت عند الإنهاء أو فقدان التركيز (يعادل onchange في HTML)
class CommitField extends StatefulWidget {
  const CommitField({super.key, required this.value, required this.onCommit, this.decimal = false, this.enabled = true});
  final String value;
  final ValueChanged<String> onCommit;
  final bool decimal;
  final bool enabled;
  @override
  State<CommitField> createState() => _CommitFieldState();
}

class _CommitFieldState extends State<CommitField> {
  late final TextEditingController _c = TextEditingController(text: widget.value);
  final FocusNode _f = FocusNode();

  @override
  void initState() {
    super.initState();
    _f.addListener(() {
      if (!_f.hasFocus) widget.onCommit(_c.text);
    });
  }

  @override
  void didUpdateWidget(covariant CommitField old) {
    super.didUpdateWidget(old);
    if (!_f.hasFocus && _c.text != widget.value) _c.text = widget.value;
  }

  @override
  void dispose() {
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        focusNode: _f,
        enabled: widget.enabled,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: ts(14),
        keyboardType: TextInputType.numberWithOptions(decimal: widget.decimal),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        decoration: appInput(pad: const EdgeInsets.all(10), radius: 10).copyWith(fillColor: Colors.white),
        onSubmitted: (v) {
          widget.onCommit(v);
          _f.unfocus();
        },
      );
}

class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key});
  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  final _customer = TextEditingController();
  final _date = TextEditingController();
  final _exporter = InvoiceExporter();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    if (_customer.text != s.draft.customer) _customer.text = s.draft.customer;
    final d = s.draft.date.isEmpty ? todayStr() : s.draft.date;
    if (_date.text != d) _date.text = d;
  }

  @override
  void dispose() {
    _customer.dispose();
    _date.dispose();
    super.dispose();
  }

  bool _validate(AppState s) {
    if (s.items.isEmpty) {
      toast(s.invoiceType == 'sale' ? 'الفاتورة فارغة' : 'قائمة النواقص فارغة');
      return false;
    }
    return true;
  }

  ReceiptData _data(AppState s) => buildReceipt(
        isSale: s.invoiceType == 'sale',
        draft: s.draft,
        rate: s.rate,
        shopName: s.shopName,
        categoryNameOf: s.categoryName,
      );

  Future<void> _makeImage() async {
    final s = context.read<AppState>();
    if (!_validate(s)) return;
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;
    try {
      final data = _data(s);
      final bytes = await withBusy('جارٍ تجهيز صورة الفاتورة...', () => _exporter.renderImage(ctx, data));
      if (!mounted) return;
      await showShareSheet(context, exporter: _exporter, kind: ShareKind.image, bytes: bytes, isSale: data.isSale);
    } catch (_) {
      toast('حدث خطأ أثناء توليد الصورة');
    }
  }

  Future<void> _makePdf() async {
    final s = context.read<AppState>();
    if (!_validate(s)) return;
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;
    try {
      final data = _data(s);
      final bytes = await withBusy('جارٍ تجهيز ملف PDF...', () => _exporter.renderPdf(ctx, data));
      if (!mounted) return;
      await showShareSheet(context, exporter: _exporter, kind: ShareKind.pdf, bytes: bytes, isSale: data.isSale);
    } catch (_) {
      toast('حدث خطأ أثناء إنشاء ملف PDF');
    }
  }

  Future<void> _pickDate(AppState s) async {
    DateTime initial = DateTime.now();
    try {
      initial = DateTime.parse(s.draft.date);
    } catch (_) {}
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null && mounted) {
      s.setDate('${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final sale = s.invoiceType == 'sale';
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(15, 16, 15, 24),
            children: [
              const AppHeader(),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 13),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('الفواتير', style: ts(19, w: 900)),
                  AppButton(
                    label: 'فاتورة جديدة',
                    kind: BtnKind.plain,
                    onTap: () async {
                      if (await confirmDialog(context, 'بدء فاتورة جديدة؟')) {
                        s.clearInvoice();
                        toast('تم إنشاء فاتورة جديدة');
                      }
                    },
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(children: [
                  Expanded(child: _typeBtn('🧾 فاتورة بيع', sale, () => s.setInvoiceType('sale'))),
                  const SizedBox(width: 10),
                  Expanded(child: _typeBtn('🛒 فاتورة مواد بدك تشتريها للمحل', !sale, () => s.setInvoiceType('shortage'))),
                ]),
              ),
              CardBox(
                child: Column(children: [
                  LabeledField(
                    label: sale ? 'اسم الزبون (اختياري)' : 'اسم المورد أو المحل (اختياري)',
                    child: TextField(
                      controller: _customer,
                      style: ts(14),
                      decoration: appInput(hint: sale ? 'اسم الزبون' : 'اسم المورد أو المحل'),
                      onChanged: (v) => context.read<AppState>().setCustomer(v),
                    ),
                  ),
                  LabeledField(
                    label: 'تاريخ الفاتورة',
                    bottom: 0,
                    child: TextField(
                      controller: _date,
                      readOnly: true,
                      textDirection: TextDirection.ltr,
                      style: ts(14),
                      decoration: appInput(),
                      onTap: () => _pickDate(s),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: AppButton(
                  label: sale ? '＋ أضف مواد إلى الفاتورة' : '＋ أضف المواد الناقصة',
                  full: true,
                  fontSize: 15,
                  radius: 16,
                  padding: const EdgeInsets.all(15),
                  onTap: () => showPickerSheet(context),
                ),
              ),
              if (s.items.isEmpty)
                EmptyBox(
                  title: sale ? 'الفاتورة فارغة' : 'قائمة النواقص فارغة',
                  text: sale ? 'أضف المواد التي تريد بيعها.' : 'أضف المواد التي تحتاج إلى شرائها للمحل.',
                )
              else
                for (final it in List.of(s.items)) _itemCard(s, it, sale),
              if (sale) ...[_currencyChoice(s), _totalBox(s)],
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Row(children: [
                  Expanded(child: AppButton(label: '📄 طباعة PDF', full: true, onTap: _makePdf)),
                  const SizedBox(width: 10),
                  Expanded(child: AppButton(label: '🖼️ توليد صورة', kind: BtnKind.soft, full: true, onTap: _makeImage)),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeBtn(String label, bool active, VoidCallback onTap) => Material(
        color: active ? C.green2 : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: active ? C.green : C.line, width: 2),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
            child: Text(label, textAlign: TextAlign.center, style: ts(14, w: 900, color: active ? C.green : C.ink)),
          ),
        ),
      );

  Widget _itemCard(AppState s, InvoiceItem it, bool sale) {
    final lineUsd = it.priceUsd * it.qty;
    final catName = s.categoryName(it.categoryId);
    Widget lbl(String t) => Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(t, style: ts(11, w: 800, color: C.muted)));
    return Container(
      key: ObjectKey(it),
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: C.line), borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(child: Text(it.name, style: ts(13, w: 700))),
            AppButton(label: 'حذف', kind: BtnKind.danger, padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6), onTap: () => s.removeItem(it)),
          ]),
        ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              lbl(sale ? 'الكمية' : 'الكمية المطلوبة'),
              CommitField(value: qtyStr(it.qty), decimal: true, onCommit: (v) => s.changeQty(it, v)),
            ]),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: sale
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    lbl('سعر المادة (${it.currency == 'USD' ? 'دولار' : 'سوري'})'),
                    CommitField(
                      value: it.currency == 'USD' ? plain(it.priceUsd) : plain(it.priceUsd * s.rate, 0),
                      decimal: true,
                      onCommit: (v) {
                        if (!s.changePrice(it, v)) toast('أدخل سعر الصرف أولاً');
                      },
                    ),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    lbl('الصنف'),
                    CommitField(value: catName.isEmpty ? 'بدون صنف' : catName, enabled: false, onCommit: (_) {}),
                  ]),
          ),
        ]),
        if (sale)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Seg(
                options: const [('USD', 'دولار'), ('SYP', 'سوري')],
                value: it.currency,
                onChanged: (v) => s.itemCurrency(it, v),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(it.currency == 'USD' ? money(lineUsd) : sypText(lineUsd * s.rate),
                    style: ts(13, w: 700, color: C.green)),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _currencyChoice(AppState s) {
    Widget big(String label, String cur) {
      final active = s.draft.currency == cur;
      return Expanded(
        child: Material(
          color: active ? C.green2 : const Color(0xFFFAFCFB),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: active ? C.green : C.line, width: 2),
          ),
          child: InkWell(
            customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onTap: () => s.setTotalCurrency(cur),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
              child: Text(label, textAlign: TextAlign.center, style: ts(15, w: 900, color: active ? C.green : C.ink)),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: C.line), borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('بدك سعر الفاتورة دولار أما سوري؟', textAlign: TextAlign.center, style: ts(14, w: 900)),
        ),
        Row(children: [big('💵 دولار', 'USD'), const SizedBox(width: 9), big('🇸🇾 سوري', 'SYP')]),
      ]),
    );
  }

  Widget _totalBox(AppState s) {
    final usd = s.items.fold<double>(0, (a, i) => a + i.priceUsd * i.qty);
    final syp = usd * s.rate;
    final isUsd = s.draft.currency == 'USD';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(color: C.deep, borderRadius: BorderRadius.circular(19)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('المبلغ الإجمالي', style: ts(13, w: 700, color: const Color(0xCCFFFFFF))),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(isUsd ? money(usd) : sypText(syp), style: ts(27, w: 700, color: Colors.white)),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              s.rate != 0
                  ? (isUsd ? 'ما يعادل ${sypText(syp)}' : 'ما يعادل ${money(usd)}')
                  : 'أدخل سعر الصرف لعرض العملة الأخرى',
              style: ts(13, w: 700, color: const Color(0xCCFFFFFF)),
            ),
          ),
        ),
      ]),
    );
  }
}
