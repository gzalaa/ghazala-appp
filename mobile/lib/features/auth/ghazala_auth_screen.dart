import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Native email/password sign-in and account creation for GHAZALA.
class GhazalaAuthScreen extends StatefulWidget {
  const GhazalaAuthScreen({super.key});

  @override
  State<GhazalaAuthScreen> createState() => _GhazalaAuthScreenState();
}

class _GhazalaAuthScreenState extends State<GhazalaAuthScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _createAccount = false;
  bool _busy = false;
  bool _showPassword = false;
  String? _message;
  String? _error;

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() { _busy = true; _error = null; _message = null; });
    try {
      final email = _email.text.trim();
      final password = _password.text;
      if (email.isEmpty || !email.contains('@')) {
        throw const AuthException('اكتب بريدًا إلكترونيًا صحيحًا.');
      }
      if (password.length < 8) {
        throw const AuthException('كلمة المرور يجب ألا تقل عن 8 أحرف.');
      }
      if (_createAccount) {
        if (_name.text.trim().isEmpty) {
          throw const AuthException('اكتب الاسم الذي سيظهر في غزالة.');
        }
        if (password != _confirm.text) {
          throw const AuthException('تأكيد كلمة المرور غير مطابق.');
        }
        final response = await _client.auth.signUp(
          email: email,
          password: password,
          data: {'display_name': _name.text.trim()},
        );
        if (response.session == null) {
          setState(() => _message =
              'تم إنشاء الحساب. راجع بريدك الإلكتروني واضغط رابط التأكيد، ثم سجّل الدخول.');
        }
      } else {
        await _client.auth.signInWithPassword(email: email, password: password);
      }
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'تعذر إتمام العملية. تحقق من الاتصال وحاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'اكتب بريدك الإلكتروني أولًا.');
      return;
    }
    setState(() { _busy = true; _error = null; _message = null; });
    try {
      await _client.auth.resetPasswordForEmail(email);
      setState(() => _message = 'أرسلنا رابط استعادة كلمة المرور إلى بريدك.');
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'تعذر إرسال رابط الاستعادة. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: const Color(0xFFD5B46A)),
    filled: true,
    fillColor: const Color(0xFF211B2B),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none),
  );

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD5B46A);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF21152D), Color(0xFF0D0B12), Color(0xFF08070B)]),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SizedBox(height: 24),
                  const Icon(Icons.auto_awesome, size: 62, color: gold),
                  const SizedBox(height: 12),
                  const Text('GHAZALA', textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 31, letterSpacing: 5,
                      color: gold, fontWeight: FontWeight.w800)),
                  const Text('غزالة • مساحتك للصوت والتواصل',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 15)),
                  const SizedBox(height: 34),
                  Text(_createAccount ? 'إنشاء حساب جديد' : 'تسجيل الدخول',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 22),
                  if (_createAccount) ...[
                    TextField(controller: _name, textDirection: TextDirection.rtl,
                      decoration: _decoration('الاسم الظاهر', Icons.person_outline)),
                    const SizedBox(height: 13),
                  ],
                  TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: _decoration('البريد الإلكتروني', Icons.email_outlined)),
                  const SizedBox(height: 13),
                  TextField(controller: _password, obscureText: !_showPassword,
                    decoration: _decoration('كلمة المرور', Icons.lock_outline).copyWith(
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                        icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                      ),
                    )),
                  if (_createAccount) ...[
                    const SizedBox(height: 13),
                    TextField(controller: _confirm, obscureText: true,
                      decoration: _decoration('تأكيد كلمة المرور', Icons.lock_reset)),
                  ],
                  if (!_createAccount)
                    Align(alignment: Alignment.centerLeft,
                      child: TextButton(onPressed: _busy ? null : _resetPassword,
                        child: const Text('نسيت كلمة المرور؟'))),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent)),
                  ],
                  if (_message != null) ...[
                    const SizedBox(height: 8),
                    Text(_message!, textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.lightGreenAccent)),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(height: 52, child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: gold,
                      foregroundColor: const Color(0xFF17111D),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: _busy ? null : _submit,
                    child: _busy ? const SizedBox(width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(_createAccount ? 'إنشاء الحساب' : 'دخول',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  )),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: _busy ? null : () => setState(() {
                      _createAccount = !_createAccount;
                      _error = null;
                      _message = null;
                    }),
                    child: Text(_createAccount
                      ? 'لديك حساب بالفعل؟ سجّل الدخول'
                      : 'ليس لديك حساب؟ أنشئ حسابًا جديدًا',
                      style: const TextStyle(color: gold)),
                  ),
                  const SizedBox(height: 22),
                  const Text('نسخة اختبار • لا توجد مدفوعات حقيقية مفعّلة',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white38, fontSize: 11)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
