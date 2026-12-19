import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final displayName = TextEditingController();
  bool loading = false;
  bool isSignUp = false;
  String? message;
  String? error;

  Future<void> submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
      message = null;
    });

    try {
      final auth = Supabase.instance.client.auth;
      final emailValue = email.text.trim();
      final passwordValue = password.text;

      if (isSignUp) {
        final name = displayName.text.trim();
        if (name.isEmpty) {
          throw StateError('اكتب الاسم الذي سيظهر للآخرين.');
        }
        if (passwordValue.length < 8) {
          throw StateError('كلمة المرور يجب ألا تقل عن 8 أحرف.');
        }

        final response = await auth.signUp(
          email: emailValue,
          password: passwordValue,
          data: {
            'display_name': name,
            'preferred_language': 'ar',
          },
        );

        if (response.session == null && mounted) {
          setState(() {
            message = 'تم إنشاء طلب الحساب. راجع بريدك الإلكتروني لتأكيد الحساب ثم سجّل الدخول.';
            isSignUp = false;
          });
        }
      } else {
        await auth.signInWithPassword(
          email: emailValue,
          password: passwordValue,
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } on StateError catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'تعذر إكمال العملية. راجع البيانات وحاول مرة أخرى.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    displayName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    const Icon(
                      Icons.graphic_eq_rounded,
                      size: 76,
                      color: Color(0xFFB78BFF),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'غزالة',
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      isSignUp ? 'أنشئ حسابك وابدأ التواصل' : 'مساحتك للصوت والتواصل',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 30),
                    if (isSignUp) ...[
                      TextField(
                        controller: displayName,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'الاسم الظاهر',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'البريد الإلكتروني',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: password,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: isSignUp
                          ? const [AutofillHints.newPassword]
                          : const [AutofillHints.password],
                      onSubmitted: (_) => loading ? null : submit(),
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        helperText: isSignUp ? '8 أحرف على الأقل' : null,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    if (message != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.lightGreenAccent),
                        ),
                      ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: loading ? null : submit,
                        child: loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(isSignUp ? 'إنشاء الحساب' : 'تسجيل الدخول'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: loading
                          ? null
                          : () => setState(() {
                                isSignUp = !isSignUp;
                                error = null;
                                message = null;
                              }),
                      child: Text(
                        isSignUp
                            ? 'لديك حساب بالفعل؟ تسجيل الدخول'
                            : 'ليس لديك حساب؟ إنشاء حساب جديد',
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
