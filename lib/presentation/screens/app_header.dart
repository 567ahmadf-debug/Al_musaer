import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../sheets/settings_sheet.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 18),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: C.green,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [BoxShadow(color: Color(0x3516866B), blurRadius: 15, offset: Offset(0, 6))],
              ),
              child: Text('م', style: ts(23, w: 900, color: Colors.white)),
            ),
            const SizedBox(width: 11),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('المسعّر', style: ts(22, w: 900)),
              Text('أسعارك واضحة… وحسابك أسهل', style: ts(11, color: C.muted)),
            ]),
          ]),
          Semantics(
            label: 'الإعدادات',
            button: true,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => showSettingsSheet(context),
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: C.line),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: kShadow,
                  ),
                  child: const Text('⚙', style: TextStyle(fontSize: 20, color: C.ink)),
                ),
              ),
            ),
          ),
        ]),
      );
}
