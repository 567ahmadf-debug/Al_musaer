import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/toast.dart';
import '../state/app_state.dart';

class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key});
  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final _code = TextEditingController();
  String? _request;
  String? _requestError;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadRequest();
  }

  Future<void> _loadRequest() async {
    try {
      final r = await context.read<AppState>().requestCode();
      if (mounted) setState(() => _request = r);
    } catch (e) {
      if (mounted) setState(() => _requestError = e.toString());
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    if (d?.text != null) setState(() => _code.text = d!.text!.trim());
  }

  Future<void> _activate() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = 'الصق رمز التفعيل أولاً');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await context.read<AppState>().activate(_code.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
    if (err == null) toast('تم تفعيل المسعّر بنجاح');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final msg = _error ?? s.licenseMessage;
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              const SizedBox(height: 8),
              Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: C.green, borderRadius: BorderRadius.circular(16)),
                  child: Text('م', style: ts(23, w: 900, color: Colors.white)),
                ),
                const SizedBox(width: 11),
                Text('تفعيل المسعّر', style: ts(22, w: 900)),
              ]),
              const SizedBox(height: 18),
              CardBox(
                title: '١) أرسل رمز الطلب إلى المطوّر',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('هذا الرمز خاص بهذا الهاتف فقط. أرسله إلى أحمد الفران ليصدر لك رمز التفعيل.',
                      style: ts(12, color: C.muted, height: 1.8)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(color: const Color(0xFFF0F7F3), borderRadius: BorderRadius.circular(12)),
                    child: _request != null
                        ? SelectableText(_request!, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 11, fontFamily: 'monospace', height: 1.5))
                        : Text(_requestError ?? 'جارٍ تجهيز الرمز...', style: ts(12, color: _requestError != null ? C.red : C.muted)),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: AppButton(
                        label: 'نسخ',
                        kind: BtnKind.soft,
                        full: true,
                        onTap: _request == null
                            ? null
                            : () async {
                                await Clipboard.setData(ClipboardData(text: _request!));
                                toast('تم نسخ رمز الطلب');
                              },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'إرسال',
                        full: true,
                        onTap: _request == null ? null : () => Share.share(_request!, subject: 'رمز طلب تفعيل المسعّر'),
                      ),
                    ),
                  ]),
                ]),
              ),
              CardBox(
                title: '٢) أدخل رمز التفعيل',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(
                    controller: _code,
                    minLines: 3,
                    maxLines: 6,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                    decoration: appInput(hint: 'الصق رمز التفعيل هنا'),
                  ),
                  if (msg != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(msg, style: ts(12, w: 700, color: C.red, height: 1.7)),
                    ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: AppButton(label: 'لصق', kind: BtnKind.plain, full: true, onTap: _paste)),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: AppButton(label: _busy ? 'جارٍ التحقق...' : 'تفعيل', full: true, onTap: _busy ? null : _activate)),
                  ]),
                ]),
              ),
              CardBox(
                title: 'للتواصل وشراء التطبيق',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('أحمد الفران — الدعم الفني والصيانة وشراء التطبيق', style: ts(12, color: C.muted)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: AppButton(label: '0944958083', kind: BtnKind.soft, full: true, onTap: () => launchUrl(Uri.parse('tel:0944958083')))),
                    const SizedBox(width: 10),
                    Expanded(child: AppButton(label: '0983774313', kind: BtnKind.soft, full: true, onTap: () => launchUrl(Uri.parse('tel:0983774313')))),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
