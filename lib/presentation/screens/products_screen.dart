import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/product_tile.dart';
import '../sheets/categories_sheet.dart';
import '../sheets/product_details_sheet.dart';
import '../sheets/product_form_sheet.dart';
import '../state/app_state.dart';
import 'app_header.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _rate = TextEditingController();
  final _search = TextEditingController();
  final _rateFocus = FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // مزامنة حقل الصرف مع الحالة (مثلاً بعد استعادة نسخة احتياطية)
    final s = Provider.of<AppState>(context);
    if (!_rateFocus.hasFocus) {
      final t = s.rate == 0 ? '' : plain(s.rate);
      if (_rate.text != t) _rate.text = t;
    }
  }

  @override
  void dispose() {
    _rate.dispose();
    _search.dispose();
    _rateFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.filteredProducts;
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(15, 16, 15, 0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const AppHeader(),
                    _ratePanel(s),
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 13),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('مواد المتجر', style: ts(19, w: 900)),
                        Text('${s.products.length} مادة', style: ts(14, color: C.muted)),
                      ]),
                    ),
                    _searchBox(s),
                    _chips(s),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: AppButton(
                        label: '＋ إضافة مادة جديدة',
                        full: true,
                        fontSize: 15,
                        radius: 16,
                        padding: const EdgeInsets.all(15),
                        onTap: () => showProductForm(context),
                      ),
                    ),
                  ]),
                ),
              ),
              if (list.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  sliver: SliverToBoxAdapter(
                    child: EmptyBox(
                      title: s.products.isNotEmpty ? 'ما لقينا نتائج مطابقة' : 'لسا ما أضفت مواد',
                      text: s.products.isNotEmpty
                          ? 'جرّب كلمة ثانية أو اختر صنفاً آخر'
                          : 'اضغط على زر إضافة مادة وابدأ بإدخال أسعارك.',
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  sliver: SliverList.builder(
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final p = list[i];
                      final cat = s.categoryName(p.categoryId);
                      return ProductTile(
                        product: p,
                        subtitle: cat.isEmpty ? 'بدون صنف' : cat,
                        onTap: () => showProductDetails(context, p.id),
                        trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(money(p.saleUsd), style: ts(14, w: 900, color: C.green)),
                          ),
                          Text(s.rate != 0 ? sypText(p.saleUsd * s.rate) : 'حدّد الصرف',
                              style: ts(11, color: C.muted)),
                        ]),
                      );
                    },
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ratePanel(AppState s) => Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: [Color(0xFF155D4D), Color(0xFF16866B)],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x2212674E), blurRadius: 24, offset: Offset(0, 9))],
        ),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('سعر صرف الدولار اليوم', style: ts(13, w: 800, color: Colors.white)),
              Text('حدّثه عندما يتغير سعر السوق', style: ts(11, color: const Color(0xBFFFFFFF))),
            ]),
            const Text('💱', style: TextStyle(fontSize: 18)),
          ]),
          const SizedBox(height: 9),
          Row(children: [
            Text('1\$ =', style: ts(14, color: Colors.white)),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _rate,
                focusNode: _rateFocus,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                cursorColor: Colors.white,
                style: ts(21, w: 900, color: Colors.white),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0x20FFFFFF),
                  hintText: 'أدخل سعر الدولار',
                  hintStyle: ts(16, w: 600, color: const Color(0x99FFFFFF)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                onChanged: (v) => context.read<AppState>().setRate(n(v)),
              ),
            ),
            const SizedBox(width: 8),
            Text('ل.س', style: ts(14, color: Colors.white)),
          ]),
        ]),
      );

  Widget _searchBox(AppState s) => Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: C.line),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(children: [
          const Text('🔎', style: TextStyle(fontSize: 15)),
          const SizedBox(width: 9),
          Expanded(
            child: TextField(
              controller: _search,
              style: ts(14),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'ابحث عن مادة أو صنف...',
                hintStyle: ts(14, color: const Color(0xFFA2AFAA)),
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                isDense: true,
              ),
              onChanged: (v) => context.read<AppState>().setSearch(v),
            ),
          ),
        ]),
      );

  Widget _chips(AppState s) {
    final cats = [('all', 'الكل'), ...s.categories.map((c) => (c.id, c.name))];
    Widget chip(String label, bool active, VoidCallback onTap) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: Material(
            color: active ? C.green : Colors.white,
            shape: StadiumBorder(side: BorderSide(color: active ? C.green : C.line)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                child: Text(label, style: ts(12, w: 800, color: active ? Colors.white : C.muted)),
              ),
            ),
          ),
        );
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(top: 2, bottom: 12),
        children: [
          for (final c in cats) chip(c.$2, s.activeCategory == c.$1, () => context.read<AppState>().setCategory(c.$1)),
          chip('＋ صنف جديد', false, () => showCategoriesSheet(context)),
        ],
      ),
    );
  }
}
