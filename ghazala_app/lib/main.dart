import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:livekit_client/livekit_client.dart';
import 'app/ghazala_app.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? startupError;

  try {
    await LiveKitClient.initialize();

    final url = supabaseUrl.trim();
    final anonKey = supabaseAnonKey.trim();

    if (url.isEmpty || anonKey.isEmpty) {
      throw StateError(
        'إعدادات Supabase غير مكتملة. تأكد من تمرير '
        'SUPABASE_URL وSUPABASE_ANON_KEY عند بناء التطبيق.',
      );
    }

    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
  } catch (error, stackTrace) {
    startupError = error;
    debugPrint('GHAZALA startup initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  if (startupError == null) {
    runApp(const GhazalaApp());
  } else {
    runApp(_StartupFailureApp(error: startupError));
  }
}

class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GHAZALA',
      home: Scaffold(
        backgroundColor: const Color(0xFF171323),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFE7B85C),
                    size: 56,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'تعذّر تشغيل غزالة',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'حدث خطأ أثناء تهيئة خدمات التطبيق. '
                    'يرجى مراجعة إعدادات البناء ثم إعادة تشغيل التطبيق.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFD7D1E2),
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SelectableText(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFE7B85C),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
