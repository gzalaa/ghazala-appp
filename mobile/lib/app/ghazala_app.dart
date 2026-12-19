import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app_theme.dart';
import 'app_gate.dart';

class GhazalaApp extends StatelessWidget {
  const GhazalaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'غزالة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: GhazalaAppTheme.dark,
      home: const AppGate(),
    );
  }
}
