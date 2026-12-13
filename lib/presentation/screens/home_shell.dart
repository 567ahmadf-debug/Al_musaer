import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'invoice_screen.dart';
import 'products_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: IndexedStack(index: _index, children: const [ProductsScreen(), InvoiceScreen()]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: Color(0xEDFFFFFF), border: Border(top: BorderSide(color: C.line))),
        padding: EdgeInsets.fromLTRB(10, 8, 10, 8 + MediaQuery.of(context).padding.bottom),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Row(children: [
              _nav(0, '📦', 'المواد'),
              const SizedBox(width: 8),
              _nav(1, '🧾', 'الفواتير'),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _nav(int i, String icon, String label) {
    final active = _index == i;
    return Expanded(
      child: Material(
        color: active ? C.green2 : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _index = i),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(icon, style: const TextStyle(fontSize: 20)),
              Text(label, style: ts(11, w: 800, color: active ? C.green : const Color(0xFF87948F))),
            ]),
          ),
        ),
      ),
    );
  }
}
