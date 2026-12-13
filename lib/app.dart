import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/nav.dart';
import 'core/theme.dart';
import 'presentation/screens/activation_screen.dart';
import 'presentation/screens/home_shell.dart';
import 'presentation/state/app_state.dart';
import 'widgets/common.dart';

class MusaerApp extends StatelessWidget {
  const MusaerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'المسعّر',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        theme: buildTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const _Gate(),
      );
}

class _Gate extends StatelessWidget {
  const _Gate();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (!s.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: C.green)));
    }
    if (s.startupError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(s.startupError!, textAlign: TextAlign.center, style: ts(14, w: 700)),
              const SizedBox(height: 16),
              AppButton(label: 'إعادة المحاولة', onTap: s.init),
            ]),
          ),
        ),
      );
    }
    return s.licensed ? const HomeShell() : const ActivationScreen();
  }
}
