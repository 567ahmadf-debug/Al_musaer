import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/toast.dart';
import '../../widgets/ui_helpers.dart';
import '../state/app_state.dart';
import 'sheet_frame.dart';

Future<void> showSettingsSheet(BuildContext context) =>
    showAppSheet<void>(context, title: 'الإعدادات', builder: (_) => const _Settings());

class _Settings extends StatefulWidget {
  const _Settings();
  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  late final TextEditingController _shop;

  @override
  void initState() {
    super.initState();
    _shop = TextEditingController(text: context.read<AppState>().shopName);
  }

  @override
  void dispose() {
    _shop.dispose();
    super.dispose();
  }

  Future<void> _call(String number) async {
    final ok = await launchUrl(Uri.parse('tel:$number'));
    if (!ok) toast('تعذر فتح تطبيق الاتصال');
  }

  Future<void> _backup() async {
    final s = context.read<AppState>();
    try {
      final bytes = await withBusy('جارٍ تجهيز النسخة الاحتياطية...', s.exportBackup);
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'حفظ النسخة الاحتياطية',
        fileName: 'almusaer-backup-${todayStr()}.zip',
        bytes: bytes,
      );
      if (path != null) toast('تم حفظ النسخة الاحتياطية (البيانات والصور)');
    } catch (e) {
      await runGuarded(() async => throw e);
    }
  }

  Future<void> _restore() async {
    final s = context.read<AppState>();
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
      if (r == null || r.files.isEmpty) return;
      final f = r.files.first;
      if (!(f.name.toLowerCase().endsWith('.zip'))) {
        toast('اختر ملف نسخة احتياطية بصيغة zip');
        return;
      }
      if (!mounted) return;
      if (!await confirmDialog(context, 'سيتم استبدال بياناتك الحالية بالنسخة المختارة. هل تريد المتابعة؟')) return;
      final Uint8List? bytes = f.bytes;
      if (bytes == null) {
        toast('تعذر قراءة الملف');
        return;
      }
      final ok = await runGuarded(() => withBusy('جارٍ استعادة النسخة...', () => s.restoreBackup(bytes)));
      if (ok && mounted) {
        Navigator.of(context).pop();
        toast('تمت استعادة البيانات');
      }
    } catch (e) {
      await runGuarded(() async => throw e);
    }
  }

  Widget _contactRow(String title, String sub, {String? number}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: ts(13, w: 700)),
              Text(sub, style: ts(11, color: C.muted)),
            ]),
          ),
          if (number != null) AppButton(label: 'اتصال', kind: BtnKind.soft, onTap: () => _call(number)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LabeledField(
            label: 'اسم المتجر الذي يظهر على الفاتورة',
            child: TextField(controller: _shop, style: ts(14), decoration: appInput(hint: 'اسم المتجر')),
          ),
          AppButton(
            label: 'حفظ',
            full: true,
            onTap: () async {
              final ok = await runGuarded(() => context.read<AppState>().saveShopName(_shop.text));
              if (ok && mounted) {
                toast('تم حفظ الإعدادات');
                Navigator.of(context).pop();
              }
            },
          ),
        ]),
      ),
      CardBox(
        title: 'التواصل والصيانة وشراء التطبيق',
        child: Column(children: [
          _contactRow('أحمد الفران', 'للدعم الفني والصيانة وشراء التطبيق'),
          _contactRow('0944958083', 'رقم التواصل الأول', number: '0944958083'),
          _contactRow('0983774313', 'رقم التواصل الثاني', number: '0983774313'),
        ]),
      ),
      CardBox(
        title: 'النسخ الاحتياطي',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AppButton(label: '⬇ حفظ نسخة احتياطية', kind: BtnKind.soft, full: true, onTap: _backup),
          const SizedBox(height: 8),
          AppButton(label: 'استعادة نسخة احتياطية', kind: BtnKind.plain, full: true, onTap: _restore),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('النسخة تشمل المواد والأصناف والصور والإعدادات. الترخيص مرتبط بالهاتف ولا يُنقل مع النسخة.',
                style: ts(11, color: C.muted, height: 1.7)),
          ),
        ]),
      ),
      if (s.license != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('الترخيص: ${s.license!.id}', textAlign: TextAlign.center, style: ts(11, color: C.muted)),
        ),
      Text('المسعّر • يعمل دون اتصال بالإنترنت', textAlign: TextAlign.center, style: ts(11, color: C.muted)),
    ]);
  }
}
