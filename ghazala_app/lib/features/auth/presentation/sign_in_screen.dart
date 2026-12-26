import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _callbackUrl = 'com.ghazala.app://login-callback/';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _logoPulse;

  @override
  void initState() {
    super.initState();
    _logoPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);
  }
  final _displayName = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _useEmail = true;
  bool _isSignUp = false;
  bool _sending = false;
  bool _codeSent = false;
  String? _error;
  String? _message;

  @override
  void dispose() {
    _logoPulse.dispose();
    _displayName.dispose();
    _phone.dispose();
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _googleSignIn() async {
    if (_sending) return;
    setState(() { _sending = true; _error = null; _message = null; });
    try {
      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _callbackUrl,
        // Use the system browser so the OAuth deep link returns to the app
        // instead of leaving an embedded browser on a blank callback page.
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw const AuthException('تعذر فتح صفحة تسجيل الدخول عبر Google.');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر بدء تسجيل الدخول عبر Google. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _normalizedPhone() {
    var value = _phone.text.trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (value.startsWith('00')) value = '+${value.substring(2)}';
    if (value.startsWith('01')) value = '+20${value.substring(1)}';
    if (value.startsWith('20')) value = '+$value';
    if (!RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(value)) {
      throw const FormatException('اكتب رقم الهاتف بكود الدولة، مثال: +2010XXXXXXXX');
    }
    return value;
  }

  Map<String, dynamic> _userMetadata() {
    final name = _displayName.text.trim();
    return {
      'preferred_language': 'ar',
      if (name.isNotEmpty) 'display_name': name,
    };
  }

  Future<void> _sendCode() async {
    if (_sending) return;
    FocusScope.of(context).unfocus();
    setState(() { _sending = true; _error = null; _message = null; });
    try {
      if (_useEmail) {
        final email = _email.text.trim().toLowerCase();
        if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
          throw const FormatException('اكتب بريدًا إلكترونيًا صحيحًا.');
        }
        await Supabase.instance.client.auth.signInWithOtp(
          email: email,
          shouldCreateUser: _isSignUp,
          data: _userMetadata(),
        );
        if (mounted) setState(() {
          _codeSent = true;
          _message = _isSignUp
              ? 'أرسلنا رمز إنشاء حسابك إلى بريدك الإلكتروني $email'
              : 'أرسلنا رمز تسجيل الدخول إلى بريدك الإلكتروني $email';
        });
      } else {
        final phone = _normalizedPhone();
        await Supabase.instance.client.auth.signInWithOtp(
          phone: phone,
          shouldCreateUser: _isSignUp,
          data: _userMetadata(),
        );
        if (mounted) setState(() {
          _codeSent = true;
          _message = _isSignUp
              ? 'أرسلنا رمز إنشاء حسابك برسالة SMS إلى $phone'
              : 'أرسلنا رمز تسجيل الدخول برسالة SMS إلى $phone';
        });
      }
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر إرسال رمز التحقق. تحقق من البيانات والاتصال وحاول مجددًا.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

    Future<void> _verifyCode() async {
    if (_sending) return;
    FocusScope.of(context).unfocus();
    setState(() { _sending = true; _error = null; _message = null; });
    try {
      final token = _code.text.trim();
      if (!RegExp(r'^\d{6}$').hasMatch(token)) {
        throw const FormatException('اكتب رمز التحقق المكوّن من 6 أرقام.');
      }
      if (_useEmail) {
        final email = _email.text.trim().toLowerCase();
        await Supabase.instance.client.auth.verifyOTP(email: email, token: token, type: OtpType.email);
      } else {
        final phone = _normalizedPhone();
        await Supabase.instance.client.auth.verifyOTP(phone: phone, token: token, type: OtpType.sms);
      }
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر التحقق من الرمز. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

    @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFE6C477);
    const purple = Color(0xFF21113F);
    return Scaffold(
      backgroundColor: purple,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF47266F), Color(0xFF21113F), Color(0xFF10091F)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 118,
                      height: 118,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF321D55),
                        border: Border.all(color: gold.withValues(alpha: .8), width: 1.5),
                        boxShadow: [BoxShadow(color: gold.withValues(alpha: .18), blurRadius: 35, spreadRadius: 3)],
                      ),
                      child: AnimatedBuilder(
                        animation: _logoPulse,
                        builder: (context, child) {
                          final scale = 0.96 + (_logoPulse.value * 0.04);
                          return Transform.scale(
                            scale: scale,
                            child: child,
                          );
                        },
                        child: Image.asset(
                          'assets/brand/ghazala-original.webp',
                          width: 94,
                          height: 94,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('غزالة', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: gold, letterSpacing: 1.2)),
                    const SizedBox(height: 8),
                    const Text('مساحتك للصوت والتواصل', style: TextStyle(fontSize: 15, color: Colors.white70)),
                    const SizedBox(height: 38),
                    if (_error != null)
                      _notice(_error!, const Color(0xFFFF8B8B)),
                    if (_message != null)
                      _notice(_message!, const Color(0xFFB9E7C5)),
                    if (_codeSent) ...[
                      TextField(
                        controller: _useEmail ? _email : _phone,
                        readOnly: true,
                        keyboardType: _useEmail ? TextInputType.emailAddress : TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(color: Colors.white),
                        decoration: _decoration(
                          _useEmail ? 'البريد الإلكتروني' : 'رقم الهاتف مع كود الدولة',
                          _useEmail ? Icons.email_outlined : Icons.phone_android,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _code,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(color: Colors.white, letterSpacing: 8, fontSize: 22),
                        decoration: _decoration('رمز التحقق', Icons.lock_outline).copyWith(counterText: ''),
                      ),
                      const SizedBox(height: 18),
                      _primaryButton('تأكيد الرمز', _verifyCode, _sending),
                      TextButton(
                        onPressed: _sending ? null : () => setState(() { _codeSent = false; _code.clear(); _error = null; _message = null; }),
                        child: Text(_useEmail ? 'تغيير البريد الإلكتروني' : 'تغيير رقم الهاتف', style: const TextStyle(color: gold)),
                      ),
                      TextButton(
                        onPressed: _sending ? null : _sendCode,
                        child: const Text('إعادة إرسال الرمز', style: TextStyle(color: Colors.white70)),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(child: _methodButton('تسجيل الدخول', !_isSignUp, () => setState(() { _isSignUp = false; _error = null; _message = null; }))),
                          const SizedBox(width: 10),
                          Expanded(child: _methodButton('إنشاء حساب جديد', _isSignUp, () => setState(() { _isSignUp = true; _error = null; _message = null; }))),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_isSignUp) ...[
                        TextField(
                          controller: _displayName,
                          textInputAction: TextInputAction.next,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(color: Colors.white),
                          decoration: _decoration('اسم العرض (اختياري)', Icons.person_outline),
                        ),
                        const SizedBox(height: 14),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _sending ? null : _googleSignIn,
                          icon: const Icon(Icons.g_mobiledata_rounded, size: 30),
                          label: const Text('المتابعة باستخدام Google'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: gold.withValues(alpha: .8)),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: _methodButton('البريد الإلكتروني', _useEmail, () => setState(() { _useEmail = true; _error = null; _message = null; }))),
                          const SizedBox(width: 10),
                          Expanded(child: _methodButton('رقم الهاتف', !_useEmail, () => setState(() { _useEmail = false; _error = null; _message = null; }))),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _useEmail ? _email : _phone,
                        keyboardType: _useEmail ? TextInputType.emailAddress : TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        autocorrect: false,
                        style: const TextStyle(color: Colors.white),
                        decoration: _decoration(_useEmail ? 'البريد الإلكتروني' : 'رقم الهاتف مع كود الدولة', _useEmail ? Icons.email_outlined : Icons.phone_android),
                      ),
                      const SizedBox(height: 18),
                      _primaryButton(
                        _isSignUp ? 'إرسال رمز إنشاء الحساب' : (_useEmail ? 'إرسال رمز تسجيل الدخول' : 'إرسال رمز تسجيل الدخول'),
                        _sendCode,
                        _sending,
                      ),
                    ],
                    if (_sending) ...[
                      const SizedBox(height: 18),
                      const CircularProgressIndicator(color: gold, strokeWidth: 2),
                    ],
                    const SizedBox(height: 28),
                    const Text('بالاستمرار، أنت توافق على شروط استخدام غزالة وسياسة الخصوصية.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _methodButton(String label, bool selected, VoidCallback onTap) => OutlinedButton(
    onPressed: _sending ? null : onTap,
    style: OutlinedButton.styleFrom(
      foregroundColor: selected ? const Color(0xFFE6C477) : Colors.white70,
      side: BorderSide(color: selected ? const Color(0xFFE6C477) : Colors.white24, width: selected ? 1.5 : 1),
      padding: const EdgeInsets.symmetric(vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      backgroundColor: selected ? const Color(0xFFE6C477).withValues(alpha: .10) : Colors.transparent,
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
  );

  Widget _notice(String text, Color color) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: .35))),
    child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: color)),
  );

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white70),
    prefixIcon: Icon(icon, color: const Color(0xFFE6C477)),
    filled: true,
    fillColor: Colors.white.withValues(alpha: .08),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.white.withValues(alpha: .20))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFE6C477), width: 1.5)),
  );

  Widget _primaryButton(String label, VoidCallback action, bool busy) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: busy ? null : action,
      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE6C477), foregroundColor: const Color(0xFF21113F), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    ),
  );
}
