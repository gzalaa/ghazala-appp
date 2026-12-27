import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const GhazalaApp());
}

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
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF100D17),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB78BFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF231D2D),
        ),
        useMaterial3: true,
        fontFamily: 'Cairo',
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF100D17),
          centerTitle: true,
        ),
      ),
      home: const AppGate(),
    );
  }
}

class AppGate extends StatelessWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context) {
    final configured = supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
    if (!configured) return const SetupNotice();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        if (session == null) return const SignInScreen();
        return const HomeShell();
      },
    );
  }
}

class SetupNotice extends StatelessWidget {
  const SetupNotice({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Text(
          'غزالة\nنسخة Flutter قيد التجهيز. يلزم تمرير إعدادات Supabase الآمنة وقت البناء.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, height: 1.8),
        ),
      ),
    ),
  );
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final identifier = TextEditingController();
  final code = TextEditingController();
  bool usePhone = false;
  bool createAccount = false;
  bool codeSent = false;
  bool loading = false;
  String? error;
  String? notice;

  Future<void> sendCode() async {
    final value = identifier.text.trim();
    if (value.isEmpty) {
      setState(() => error = usePhone ? 'اكتب رقم الهاتف أولاً.' : 'اكتب البريد الإلكتروني أولاً.');
      return;
    }
    if (usePhone && !RegExp(r'^\+[1-9]\d{7,14}).hasMatch(value)) {
      setState(() => error = 'اكتب رقم الهاتف بالصيغة الدولية، مثال: +2010xxxxxxxx.');
      return;
    }
    setState(() { loading = true; error = null; notice = null; });
    try {
      final auth = Supabase.instance.client.auth;
      if (usePhone) {
        await auth.signInWithOtp(phone: value, shouldCreateUser: createAccount);
      } else {
        await auth.signInWithOtp(email: value, shouldCreateUser: createAccount);
      }
      if (!mounted) return;
      setState(() {
        codeSent = true;
        notice = 'تم إرسال رمز التحقق. أدخل الرمز المكوّن من 6 أرقام.';
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر إرسال الرمز. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> verifyCode() async {
    final value = identifier.text.trim();
    final token = code.text.trim();
    if (!RegExp(r'^\d{6}).hasMatch(token)) {
      setState(() => error = 'أدخل رمز التحقق المكوّن من 6 أرقام.');
      return;
    }
    setState(() { loading = true; error = null; });
    try {
      if (usePhone) {
        await Supabase.instance.client.auth.verifyOTP(
          phone: value, token: token, type: OtpType.sms,
        );
      } else {
        await Supabase.instance.client.auth.verifyOTP(
          email: value, token: token, type: OtpType.email,
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'رمز التحقق غير صحيح أو انتهت صلاحيته.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    identifier.dispose();
    code.dispose();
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
                const Icon(Icons.graphic_eq_rounded, size: 76, color: Color(0xFFB78BFF)),
                const SizedBox(height: 12),
                const Text('غزالة', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
                const Text('مساحتك للصوت والتواصل', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 30),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('تسجيل الدخول'), icon: Icon(Icons.login)),
                    ButtonSegment(value: true, label: Text('إنشاء حساب'), icon: Icon(Icons.person_add_alt_1)),
                  ],
                  selected: {createAccount},
                  onSelectionChanged: loading || codeSent ? null : (v) => setState(() => createAccount = v.first),
                ),
                const SizedBox(height: 18),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('البريد الإلكتروني')),
                    ButtonSegment(value: true, label: Text('رقم الهاتف')),
                  ],
                  selected: {usePhone},
                  onSelectionChanged: loading || codeSent ? null : (v) => setState(() {
                    usePhone = v.first;
                    identifier.clear();
                    error = null;
                  }),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: identifier,
                  keyboardType: usePhone ? TextInputType.phone : TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: usePhone ? 'رقم الهاتف (+20...)' : 'البريد الإلكتروني',
                    border: const OutlineInputBorder(),
                  ),
                  enabled: !loading && !codeSent,
                ),
                if (codeSent) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: code,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'رمز التحقق',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                    enabled: !loading,
                  ),
                ],
                if (notice != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(notice!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB9E6C5))),
                ),
                if (error != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: loading ? null : (codeSent ? verifyCode : sendCode),
                    child: loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(codeSent ? 'تأكيد الرمز والدخول' : 'إرسال رمز التحقق'),
                  ),
                ),
                if (codeSent)
                  TextButton(
                    onPressed: loading ? null : () => setState(() {
                      codeSent = false;
                      code.clear();
                      notice = null;
                      error = null;
                    }),
                    child: const Text('تغيير البريد أو رقم الهاتف'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class WalletMenuPayload {
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final int vipLevel;
  final DateTime? vipExpiresAt;
  final List<Map<String, dynamic>> recentLedger;
  final Map<String, bool> shortcuts;

  const WalletMenuPayload({
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipLevel,
    required this.vipExpiresAt,
    required this.recentLedger,
    required this.shortcuts,
  });
}

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  WalletMenuPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadWallet();
  }

  Future<void> loadWallet() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض المحفظة.');
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(walletRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(vipRaw as Map);
      final ledgerRaw = await client.from('wallet_ledger')
        .select('kind,coin_delta,egp_delta,created_at,reference_type')
        .eq('user_id', user.id)
        .order('created_at', ascending: false).limit(10);
      final ledger = (ledgerRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      payload = WalletMenuPayload(
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipLevel: (vip['current_level'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
        recentLedger: ledger,
        shortcuts: const {
          'vip_center': true,
          'noble': false,
          'level': false,
          'group': false,
          'relationship': false,
          'store': false,
          'bag': true,
          'games': false,
          'ludo': false,
        },
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _amount(num value) => value.toString();

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadWallet,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('المحفظة والقائمة', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          if (loading) const Center(child: Padding(
            padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadWallet, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('رصيد الكوينز', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(p.coinBalance.toString(), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                const Divider(height: 24, color: Colors.white24),
                const Text('أرباح المضيف', style: TextStyle(color: Colors.white70)),
                Text('${_amount(p.hostEarningsEgp)} ج.م', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ]),
            ),
            Card(
              color: const Color(0xFF231D2D),
              margin: const EdgeInsets.only(top: 14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('مركز VIP', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('المستوى الحالي: ${p.vipLevel}'),
                  Text('رصيد VIP XP: ${p.vipXp}'),
                  Text('انتهاء الدورة: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّلة'}'),
                ]),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('القائمة المختصرة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ActionChip(
                avatar: const Icon(Icons.workspace_premium_outlined),
                label: const Text('VIP'),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم ربط بيانات VIP. تفاصيل الامتيازات ضمن مرحلة VIP النهائية.'))),
              ),
              ActionChip(
                avatar: const Icon(Icons.inventory_2_outlined),
                label: const Text('الحقيبة'),
                onPressed: () => Navigator.of(context).pop('bag'),
              ),
              const Chip(avatar: Icon(Icons.stars_outlined), label: Text('Noble - قيد التجهيز')),
              const Chip(avatar: Icon(Icons.sports_esports_outlined), label: Text('الألعاب غير مفعّلة')),
            ]),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('آخر حركات المحفظة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            if (p.recentLedger.isEmpty)
              const Text('لا توجد حركات مسجلة بعد.', style: TextStyle(color: Colors.white70)),
            ...p.recentLedger.map((entry) => Card(
              color: const Color(0xFF231D2D),
              child: ListTile(
                title: Text((entry['kind'] ?? 'حركة محفظة').toString()),
                subtitle: Text((entry['created_at'] ?? '').toString()),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${entry['coin_delta'] ?? 0} كوينز'),
                  Text('${entry['egp_delta'] ?? 0} ج.م', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
            )),
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'بوابة الشحن وتبادل العملات مؤجلان للمرحلة النهائية، والألعاب تظل مغلقة حتى اعتماد التراخيص.',
                style: TextStyle(color: Colors.white54, height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final pages = const [DiscoverScreen(), BagScreen(), AccountScreen()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('غزالة'),
        actions: [
          IconButton(
            tooltip: 'المحفظة والقائمة',
            onPressed: () async {
              final destination = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => const WalletScreen()),
              );
              if (destination == 'bag' && mounted) setState(() => selected = 1);
            },
            icon: const Icon(Icons.account_balance_wallet_outlined),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => Supabase.instance.client.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (value) => setState(() => selected = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'اكتشف'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'الحقيبة'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'حسابي'),
        ],
      ),
    );
  }
}

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> rooms = [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); loadRooms(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> loadRooms() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await Supabase.instance.client.from('rooms')
        .select('id,room_code,title,description,room_image_url,room_mode,max_seats,created_at')
        .eq('status', 'live').eq('visibility', 'public').eq('room_mode', 'voice')
        .order('created_at', ascending: false).limit(50);
      rooms = (result as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) { error = 'تعذر تحميل الغرف الصوتية حاليًا.'; }
    finally { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final term = search.text.trim().toLowerCase();
    final visible = rooms.where((r) =>
      term.isEmpty || '${r['title'] ?? ''} ${r['description'] ?? ''} ${r['room_code'] ?? ''}'.toLowerCase().contains(term)
    ).toList();
    return RefreshIndicator(
      onRefresh: loadRooms,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
            borderRadius: BorderRadius.circular(22)),
          child: const Row(children: [
            Icon(Icons.graphic_eq_rounded, size: 38, color: Color(0xFFE4C7FF)),
            SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('الغرف الصوتية', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text('اكتشف الغرف العامة المباشرة', style: TextStyle(color: Colors.white70)),
            ])),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(controller: search, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'ابحث باسم الغرفة أو رقمها',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.text.isEmpty ? null : IconButton(
              onPressed: () { search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
            filled: true, fillColor: const Color(0xFF231D2D),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
        const SizedBox(height: 12),
        Text('${visible.length} غرفة مباشرة', style: const TextStyle(color: Colors.white70)),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(36), child: CircularProgressIndicator())),
        if (!loading && error != null) Center(child: Column(children: [
          Text(error!, textAlign: TextAlign.center),
          TextButton(onPressed: loadRooms, child: const Text('إعادة المحاولة')),
        ])),
        if (!loading && error == null && visible.isEmpty)
          const Padding(padding: EdgeInsets.all(36), child: Text('لا توجد غرف صوتية عامة مباشرة الآن.', textAlign: TextAlign.center)),
        if (!loading && error == null) ...visible.map((r) => _RoomCard(
          room: r,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoomInfoScreen(room: r))),
        )),
      ]),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Map<String, dynamic> room;
  final VoidCallback onTap;
  const _RoomCard({required this.room, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    return Card(
      color: const Color(0xFF231D2D), margin: const EdgeInsets.only(bottom: 12), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Row(children: [
        SizedBox(width: 104, height: 112, child: url.isEmpty
          ? const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF)))
          : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) =>
              const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF))))),
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((room['title'] ?? 'غرفة صوتية').toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 5),
          Text((room['description'] ?? 'غرفة صوتية مباشرة').toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text('● مباشر • ${room['max_seats'] ?? 0} مقعد', style: const TextStyle(color: Color(0xFFD7B5FF), fontSize: 11)),
        ]))),
        const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.arrow_forward_ios, size: 13, color: Colors.white60)),
      ])),
    );
  }
}

class RoomInfoScreen extends StatelessWidget {
  final Map<String, dynamic> room;
  const RoomInfoScreen({super.key, required this.room});

  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    final roomId = room['id']?.toString() ?? '';
    final maxSeats = (room['max_seats'] as num?)?.toInt() ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('الغرفة الصوتية')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 210,
              child: url.isEmpty
                  ? const ColoredBox(
                      color: Color(0xFF352A42),
                      child: Icon(Icons.graphic_eq, size: 70),
                    )
                  : Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                        color: Color(0xFF352A42),
                        child: Icon(Icons.graphic_eq, size: 70),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            (room['title'] ?? 'غرفة صوتية').toString(),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            (room['description'] ?? 'لا يوجد وصف للغرفة.').toString(),
            style: const TextStyle(color: Colors.white70, height: 1.6),
          ),
          ListTile(
            leading: const Icon(Icons.confirmation_number_outlined),
            title: const Text('رقم الغرفة'),
            subtitle: Text((room['room_code'] ?? '—').toString()),
          ),
          ListTile(
            leading: const Icon(Icons.event_seat_outlined),
            title: const Text('سعة المقاعد'),
            subtitle: Text('$maxSeats مقعد'),
          ),
          const SizedBox(height: 8),
          const Text(
            'المقاعد والحضور',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (roomId.isNotEmpty)
            RoomSeatBoard(roomId: roomId, seatCapacity: maxSeats)
          else
            const Text('معرّف الغرفة غير متاح لعرض المقاعد.'),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'تحديث المقاعد مباشر من قاعدة البيانات. الانضمام الصوتي وأدوات الغرفة ستُربط بمسارات الصلاحيات المعتمدة قبل تفعيلها.',
              style: TextStyle(color: Colors.white60, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class RoomSeatBoard extends StatefulWidget {
  final String roomId;
  final int seatCapacity;

  const RoomSeatBoard({
    super.key,
    required this.roomId,
    required this.seatCapacity,
  });

  @override
  State<RoomSeatBoard> createState() => _RoomSeatBoardState();
}

class _RoomSeatBoardState extends State<RoomSeatBoard> {
  late final Stream<List<Map<String, dynamic>>> _seatStream;

  @override
  void initState() {
    super.initState();
    _seatStream = Supabase.instance.client
        .from('room_seats')
        .stream(primaryKey: ['room_id', 'seat_no'])
        .eq('room_id', widget.roomId);
  }

  Future<Map<String, Map<String, dynamic>>> _loadSeatProfiles(
    List<Map<String, dynamic>> seats,
  ) async {
    final ids = seats
        .map((seat) => seat['user_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return {};
    final rows = await Supabase.instance.client
        .from('profiles')
        .select('id,display_name,avatar_url,vip_level')
        .inFilter('id', ids);
    return {
      for (final row in rows)
        (row['id'] ?? '').toString(): Map<String, dynamic>.from(row as Map),
    };
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _seatStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'تعذر تحميل المقاعد حاليًا.',
            style: TextStyle(color: Colors.white70),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final seats = snapshot.data!;
        final profilesFuture = _loadSeatProfiles(seats);
        return FutureBuilder<Map<String, Map<String, dynamic>>>(
          future: profilesFuture,
          builder: (context, profilesSnapshot) {
            if (profilesSnapshot.hasError) {
              return const Text(
                'تعذر تحميل بيانات أصحاب المقاعد.',
                style: TextStyle(color: Colors.white70),
              );
            }
            if (!profilesSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final profiles = profilesSnapshot.data!;
            final byNumber = <int, Map<String, dynamic>>{
              for (final seat in seats)
                (seat['seat_no'] as num).toInt(): seat,
            };
            final count = widget.seatCapacity.clamp(0, 30);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${seats.where((seat) => seat['user_id'] != null).length} / $count مشغول',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: count,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                    childAspectRatio: 0.92,
                  ),
                  itemBuilder: (context, index) {
                    final seat = byNumber[index + 1];
                    final userId = seat?['user_id']?.toString();
                    final profile = userId == null ? null : profiles[userId];
                    final name = profile?['display_name']?.toString() ?? 'مقعد فارغ';
                    final avatar = profile?['avatar_url']?.toString() ?? '';
                    final vip = (profile?['vip_level'] as num?)?.toInt() ?? 0;
                    final occupied = userId != null;
                    final muted = seat?['is_muted'] == true;
                    final locked = seat?['is_locked'] == true;
                    return Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF231D2D),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: occupied
                              ? const Color(0xFFB78BFF)
                              : Colors.white12,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundImage: avatar.isEmpty
                                ? null
                                : NetworkImage(avatar),
                            child: avatar.isEmpty
                                ? Icon(
                                    locked
                                        ? Icons.lock_outline
                                        : Icons.person_outline,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10),
                          ),
                          if (vip > 0)
                            Text(
                              'VIP $vip',
                              style: const TextStyle(
                                fontSize: 9,
                                color: Color(0xFFE4C7FF),
                              ),
                            ),
                          if (occupied && muted)
                            const Icon(Icons.mic_off, size: 13),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
}


class GiftBannerOverlay extends StatelessWidget {
  final String senderName;
  final String receiverName;
  final String giftText;
  final String vipLabel;
  final String avatarUrl;
  final String giftUrl;

  const GiftBannerOverlay({
    super.key,
    required this.senderName,
    required this.receiverName,
    required this.giftText,
    required this.vipLabel,
    required this.avatarUrl,
    required this.giftUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFFEC4899), Color(0xFFF59E0B)],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFF352A42),
          backgroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
          child: avatarUrl.isEmpty ? const Icon(Icons.person, size: 18) : null,
        ),
        const SizedBox(width: 8),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${vipLabel.isEmpty ? '' : '$vipLabel  '}$senderName  ←  $receiverName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            ),
            Text(giftText, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFFEF08A), fontSize: 11)),
          ],
        )),
        const SizedBox(width: 8),
        if (giftUrl.isEmpty)
          const Icon(Icons.card_giftcard, size: 34, color: Color(0xFFFEF08A))
        else
          Image.network(giftUrl, width: 34, height: 34, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, size: 30, color: Color(0xFFFEF08A))),
      ]),
    );
  }
}

class RoomToolsBottomSheet extends StatelessWidget {
  final void Function(String action) onAction;

  const RoomToolsBottomSheet({super.key, required this.onAction});

  static Future<void> show(
    BuildContext context, {
    required void Function(String action) onAction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoomToolsBottomSheet(onAction: onAction),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF1F1633),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(child: Container(
              width: 42, height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
            )),
            _sectionTitle('الترفيهية'),
            _grid([
              ('red_envelope', 'ظرف أحمر', Icons.card_giftcard, false),
              ('salute', 'تحية', Icons.celebration, false),
              ('pk', 'PK', Icons.sports_kabaddi, false),
              ('counter', 'عداد', Icons.shield, false),
              ('lottery', 'Lottery', Icons.grid_view, false),
              ('game_center', 'مركز الألعاب', Icons.sports_esports, false),
            ]),
            _sectionTitle('أدوات الإدارة'),
            _grid([
              ('sound_effect', 'مؤثر صوتي', Icons.graphic_eq, false),
              ('music', 'موسيقى', Icons.music_note, false),
              ('room_settings', 'إعدادات', Icons.tune, false),
              ('clear_chat', 'مسح الكتابة', Icons.cleaning_services, false),
              ('kick_logs', 'سجل الطرد', Icons.person_off, false),
              ('room_bg', 'خلفية', Icons.wallpaper, false),
              ('seat_count', 'عدد المقاعد', Icons.event_seat, true),
              ('lock_room', 'قفل الغرفة', Icons.lock, false),
            ]),
            _sectionTitle('أدوات أخرى'),
            _grid([
              ('mic_toggle', 'المايك', Icons.volume_up, false),
              ('share_room', 'مشاركة', Icons.share, false),
              ('visual_effect', 'مؤثر بصري', Icons.auto_awesome, false),
              ('more_tools', 'المزيد', Icons.more_horiz, false),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 10),
    child: Text(text, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
  );

  Widget _grid(List<(String, String, IconData, bool)> items) => Wrap(
    spacing: 14,
    runSpacing: 14,
    children: items.map((item) {
      final (action, label, icon, isNew) = item;
      return SizedBox(
        width: 72,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).pop();
            onAction(action);
          },
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(color: const Color(0xFF2E224A), borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white),
              ),
              if (isNew) Positioned(
                top: -6, right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFE11D48), borderRadius: BorderRadius.circular(10)),
                  child: const Text('جديد', style: TextStyle(color: Colors.white, fontSize: 10)),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11)),
          ]),
        ),
      );
    }).toList(),
  );
}

class RoomMicControlBar extends StatelessWidget {
  final bool isMuted;
  final bool isSeatLocked;
  final VoidCallback onLockSeat;
  final VoidCallback onMuteToggle;
  final VoidCallback onInvite;
  final VoidCallback onLeaveSeat;

  const RoomMicControlBar({
    super.key,
    required this.isMuted,
    required this.isSeatLocked,
    required this.onLockSeat,
    required this.onMuteToggle,
    required this.onInvite,
    required this.onLeaveSeat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: const BoxDecoration(
        color: Color(0xFF241A3B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _button(isSeatLocked ? 'فتح المقعد' : 'قفل المقعد',
            isSeatLocked ? Icons.lock_open : Icons.lock, onLockSeat),
          _button(isMuted ? 'إلغاء الميوت' : 'ميوت',
            isMuted ? Icons.mic : Icons.mic_off, onMuteToggle),
          _button('دعوة', Icons.mail_outline, onInvite),
          _button('مغادرة المقعد', Icons.chair_alt, onLeaveSeat),
        ],
      ),
    );
  }

  Widget _button(String label, IconData icon, VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(color: const Color(0xFF362857), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ]),
    ),
  );
}

class ProfileCosmeticsPayload {
  final String userId;
  final String displayName;
  final String userCodeId;
  final String? country;
  final int followersCount;
  final String bio;
  final String? gender;
  final int? age;
  final int vipLevel;
  final int? nobleLevel;
  final bool isHost;
  final String? frameUrl;
  final String? profileBgUrl;
  final String? activeTitleLabel;
  final List<String> badgesShowcase;
  final List<Map<String, dynamic>> giftWall;
  final String? relationship;
  final String? avatarUrl;
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final DateTime? vipExpiresAt;

  const ProfileCosmeticsPayload({
    required this.userId,
    required this.displayName,
    required this.userCodeId,
    required this.country,
    required this.followersCount,
    required this.bio,
    required this.gender,
    required this.age,
    required this.vipLevel,
    required this.nobleLevel,
    required this.isHost,
    required this.frameUrl,
    required this.profileBgUrl,
    required this.activeTitleLabel,
    required this.badgesShowcase,
    required this.giftWall,
    required this.relationship,
    required this.avatarUrl,
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipExpiresAt,
  });
}

class ProfileHeaderCard extends StatelessWidget {
  final String name;
  final String idText;
  final String country;
  final int followers;
  final String bio;
  final String? avatarUrl;
  final String? frameUrl;
  final int vipLevel;
  final String? titleLabel;
  final List<String> badges;

  const ProfileHeaderCard({
    super.key,
    required this.name,
    required this.idText,
    required this.country,
    required this.followers,
    required this.bio,
    required this.avatarUrl,
    required this.frameUrl,
    required this.vipLevel,
    required this.titleLabel,
    required this.badges,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF49315F), Color(0xFF231D2D)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Stack(alignment: Alignment.center, children: [
          CircleAvatar(
            radius: 42,
            backgroundImage: avatarUrl == null || avatarUrl!.isEmpty
                ? null : NetworkImage(avatarUrl!),
            child: avatarUrl == null || avatarUrl!.isEmpty
                ? const Icon(Icons.person, size: 42) : null,
          ),
          if (frameUrl != null && frameUrl!.isNotEmpty)
            SizedBox(
              width: 104,
              height: 104,
              child: Image.network(frameUrl!, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
        ]),
        const SizedBox(height: 12),
        Text(name, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text('ID: $idText', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 5),
        Text('$country  •  $followers متابع',
          style: const TextStyle(color: Colors.white70, fontSize: 12)),
        if (vipLevel > 0) ...[
          const SizedBox(height: 8),
          Chip(
            avatar: const Icon(Icons.workspace_premium, size: 17),
            label: Text('VIP $vipLevel'),
          ),
        ],
        if (badges.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 5,
            children: badges.map((badge) => Chip(label: Text(badge))).toList(),
          ),
        ],
        if ((titleLabel ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(titleLabel!,
              style: const TextStyle(color: Color(0xFFE4C7FF))),
          ),
        if (bio.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(bio, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.6)),
          ),
      ]),
    );
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  ProfileCosmeticsPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض حسابك.');
      final profileRaw = await client.from('profiles')
        .select('id,display_name,account_code,country_code,bio,avatar_url,role,exp,level,is_verified')
        .eq('id', user.id).single();
      final profile = Map<String, dynamic>.from(profileRaw as Map);
      final summaryRaw = await client.rpc('ghazala_public_profile_summary',
        params: {'p_target_user_id': user.id});
      final summary = Map<String, dynamic>.from(summaryRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(vipRaw as Map);
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(walletRaw as Map);
      final equippedRaw = await client.rpc('ghazala_get_my_equipped_cosmetics');
      final equipped = (equippedRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final frameRows = equipped.where((e) => e['item_type'] == 'frame').toList();
      final frame = frameRows.isEmpty ? null : frameRows.first;
      final giftsRaw = await client.from('gift_events')
        .select('gift_id,quantity,total_coins,created_at')
        .eq('recipient_id', user.id)
        .order('created_at', ascending: false).limit(6);
      final gifts = (giftsRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final level = (summary['vip_level'] ?? vip['current_level'] ?? 0) as num;
      final badges = <String>[
        if (level > 0) 'VIP ${level.toInt()}',
        if (profile['is_verified'] == true) 'موثّق',
        if (summary['is_host'] == true) 'HOST',
      ];
      final titleCode = summary['vip_title_code']?.toString();
      final achievementRows = (summary['achievements'] as List? ?? [])
        .whereType<Map>().where((e) => e['title_ar'] != null).toList();
      final achievement = achievementRows.isEmpty
        ? null : Map<String, dynamic>.from(achievementRows.first);
      payload = ProfileCosmeticsPayload(
        userId: user.id,
        displayName: (profile['display_name'] ?? 'عضو غزالة').toString(),
        userCodeId: (profile['account_code'] ?? user.id.substring(0, 8)).toString(),
        country: profile['country_code']?.toString(),
        followersCount: (summary['followers_count'] as num?)?.toInt() ?? 0,
        bio: (profile['bio'] ?? '').toString(),
        gender: null,
        age: null,
        vipLevel: level.toInt(),
        nobleLevel: null,
        isHost: summary['is_host'] == true,
        frameUrl: frame?['asset_url']?.toString(),
        profileBgUrl: null,
        activeTitleLabel: titleCode == null ? achievement?['title_ar']?.toString() : 'لقب VIP ${level.toInt()}',
        badgesShowcase: badges,
        giftWall: gifts,
        relationship: null,
        avatarUrl: profile['avatar_url']?.toString(),
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadProfile,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (loading) const Padding(
            padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadProfile, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
            ProfileHeaderCard(
              name: p.displayName,
              idText: p.userCodeId,
              country: p.country ?? 'الدولة غير محددة',
              followers: p.followersCount,
              bio: p.bio,
              avatarUrl: p.avatarUrl,
              frameUrl: p.frameUrl,
              vipLevel: p.vipLevel,
              titleLabel: p.activeTitleLabel,
              badges: p.badgesShowcase,
            ),
            const SizedBox(height: 12),
            _AccountInfoCard(title: 'إحصائيات الحساب', rows: [
              'المتابعون: ${p.followersCount}',
              'الدولة: ${p.country ?? 'غير محددة'}',
              'مستوى VIP: ${p.vipLevel}',
              'رصيد VIP XP: ${p.vipXp}',
              'موعد انتهاء VIP: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّل'}',
            ]),
            _AccountInfoCard(title: 'المحفظة', rows: [
              'الكوينز: ${p.coinBalance}',
              'أرباح المضيف: ${p.hostEarningsEgp.toString()} ج.م',
            ]),
            _AccountInfoCard(title: 'حائط الهدايا', rows: p.giftWall.isEmpty
              ? ['لا توجد هدايا مستلمة بعد.']
              : p.giftWall.map((g) => 'هدية × ${g['quantity']} · ${g['total_coins']} كوينز').toList()),
          ],
        ],
      ),
    );
  }
}

class _AccountInfoCard extends StatelessWidget {
  final String title;
  final List<String> rows;
  const _AccountInfoCard({required this.title, required this.rows});
  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFF231D2D),
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...rows.map((row) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(row, style: const TextStyle(color: Colors.white70)),
        )),
      ]),
    ),
  );
}

class BagScreen extends StatefulWidget {
  const BagScreen({super.key});
  @override
  State<BagScreen> createState() => _BagScreenState();
}

class _BagScreenState extends State<BagScreen> {
  static const categories = <String, String>{
    'all': 'الكل',
    'frame': 'الإطارات',
    'bubble': 'فقاعات الدردشة',
    'entrance': 'الدخول والمركبات',
    'room_bg': 'خلفيات الغرف',
    'profile_bg': 'خلفيات الملف',
    'throne': 'العروش',
  };
  String category = 'all';
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadBag();
  }

  Future<void> loadBag() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await Supabase.instance.client.rpc('ghazala_get_my_inventory_v3');
      items = (result as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      error = 'تعذر تحميل الحقيبة. تحقق من تفعيل خدمة الحقيبة في قاعدة البيانات.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  bool matches(Map<String, dynamic> item) {
    if (category == 'all') return true;
    final type = item['item_type']?.toString() ?? '';
    if (category == 'entrance') return ['entrance', 'entrance_effect', 'vehicle'].contains(type);
    return type == category;
  }

  Future<void> equip(Map<String, dynamic> item) async {
    final id = item['inventory_id']?.toString();
    if (id == null) return;
    try {
      await Supabase.instance.client.rpc('ghazala_equip_inventory_item', params: {'p_inventory_id': id});
      await loadBag();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لم نتمكن من تفعيل العنصر.')),
      );
    }
  }

  Future<void> unequip(Map<String, dynamic> item) async {
    try {
      await Supabase.instance.client.rpc('ghazala_unequip_cosmetic',
        params: {'p_item_type': item['item_type']});
      await loadBag();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لم نتمكن من إزالة التفعيل.')),
      );
    }
  }

  String itemName(Map<String, dynamic> item) =>
      (item['name_ar'] ?? item['item_code'] ?? 'عنصر').toString();

  @override
  Widget build(BuildContext context) {
    final visible = items.where(matches).toList();
    final activeCount = items.where((e) => e['status'] == 'active').length;
    return RefreshIndicator(
      onRefresh: loadBag,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(children: [
              const Icon(Icons.inventory_2_rounded, size: 34, color: Color(0xFFE4C7FF)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('حقيبتي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text('$activeCount عنصر ساري', style: const TextStyle(color: Colors.white70)),
              ])),
            ]),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: categories.entries.map((entry) {
            final selected = category == entry.key;
            return ChoiceChip(label: Text(entry.value), selected: selected,
              onSelected: (_) => setState(() => category = entry.key));
          }).toList()),
          const SizedBox(height: 16),
          if (loading) const Center(child: Padding(
            padding: EdgeInsets.all(36), child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadBag, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && error == null && visible.isEmpty)
            const Padding(padding: EdgeInsets.all(36),
              child: Text('لا توجد عناصر في هذا القسم بعد.', textAlign: TextAlign.center)),).hasMatch(value)) {
      setState(() => error = 'اكتب رقم الهاتف بالصيغة الدولية، مثال: +2010xxxxxxxx.');
      return;
    }
    setState(() { loading = true; error = null; notice = null; });
    try {
      final auth = Supabase.instance.client.auth;
      if (usePhone) {
        await auth.signInWithOtp(phone: value, shouldCreateUser: createAccount);
      } else {
        await auth.signInWithOtp(email: value, shouldCreateUser: createAccount);
      }
      if (!mounted) return;
      setState(() {
        codeSent = true;
        notice = 'تم إرسال رمز التحقق. أدخل الرمز المكوّن من 6 أرقام.';
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر إرسال الرمز. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> verifyCode() async {
    final value = identifier.text.trim();
    final token = code.text.trim();
    if (!RegExp(r'^\\d{6}$').hasMatch(token)) {
      setState(() => error = 'أدخل رمز التحقق المكوّن من 6 أرقام.');
      return;
    }
    setState(() { loading = true; error = null; });
    try {
      if (usePhone) {
        await Supabase.instance.client.auth.verifyOTP(
          phone: value, token: token, type: OtpType.sms,
        );
      } else {
        await Supabase.instance.client.auth.verifyOTP(
          email: value, token: token, type: OtpType.email,
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'رمز التحقق غير صحيح أو انتهت صلاحيته.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    identifier.dispose();
    code.dispose();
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
                const Icon(Icons.graphic_eq_rounded, size: 76, color: Color(0xFFB78BFF)),
                const SizedBox(height: 12),
                const Text('غزالة', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
                const Text('مساحتك للصوت والتواصل', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 30),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('تسجيل الدخول'), icon: Icon(Icons.login)),
                    ButtonSegment(value: true, label: Text('إنشاء حساب'), icon: Icon(Icons.person_add_alt_1)),
                  ],
                  selected: {createAccount},
                  onSelectionChanged: loading || codeSent ? null : (v) => setState(() => createAccount = v.first),
                ),
                const SizedBox(height: 18),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('البريد الإلكتروني')),
                    ButtonSegment(value: true, label: Text('رقم الهاتف')),
                  ],
                  selected: {usePhone},
                  onSelectionChanged: loading || codeSent ? null : (v) => setState(() {
                    usePhone = v.first;
                    identifier.clear();
                    error = null;
                  }),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: identifier,
                  keyboardType: usePhone ? TextInputType.phone : TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: usePhone ? 'رقم الهاتف (+20...)' : 'البريد الإلكتروني',
                    border: const OutlineInputBorder(),
                  ),
                  enabled: !loading && !codeSent,
                ),
                if (codeSent) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: code,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'رمز التحقق',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                    enabled: !loading,
                  ),
                ],
                if (notice != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(notice!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB9E6C5))),
                ),
                if (error != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: loading ? null : (codeSent ? verifyCode : sendCode),
                    child: loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(codeSent ? 'تأكيد الرمز والدخول' : 'إرسال رمز التحقق'),
                  ),
                ),
                if (codeSent)
                  TextButton(
                    onPressed: loading ? null : () => setState(() {
                      codeSent = false;
                      code.clear();
                      notice = null;
                      error = null;
                    }),
                    child: const Text('تغيير البريد أو رقم الهاتف'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class WalletMenuPayload {
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final int vipLevel;
  final DateTime? vipExpiresAt;
  final List<Map<String, dynamic>> recentLedger;
  final Map<String, bool> shortcuts;

  const WalletMenuPayload({
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipLevel,
    required this.vipExpiresAt,
    required this.recentLedger,
    required this.shortcuts,
  });
}

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  WalletMenuPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadWallet();
  }

  Future<void> loadWallet() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض المحفظة.');
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(walletRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(vipRaw as Map);
      final ledgerRaw = await client.from('wallet_ledger')
        .select('kind,coin_delta,egp_delta,created_at,reference_type')
        .eq('user_id', user.id)
        .order('created_at', ascending: false).limit(10);
      final ledger = (ledgerRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      payload = WalletMenuPayload(
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipLevel: (vip['current_level'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
        recentLedger: ledger,
        shortcuts: const {
          'vip_center': true,
          'noble': false,
          'level': false,
          'group': false,
          'relationship': false,
          'store': false,
          'bag': true,
          'games': false,
          'ludo': false,
        },
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _amount(num value) => value.toString();

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadWallet,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('المحفظة والقائمة', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          if (loading) const Center(child: Padding(
            padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadWallet, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('رصيد الكوينز', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(p.coinBalance.toString(), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                const Divider(height: 24, color: Colors.white24),
                const Text('أرباح المضيف', style: TextStyle(color: Colors.white70)),
                Text('${_amount(p.hostEarningsEgp)} ج.م', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ]),
            ),
            Card(
              color: const Color(0xFF231D2D),
              margin: const EdgeInsets.only(top: 14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('مركز VIP', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('المستوى الحالي: ${p.vipLevel}'),
                  Text('رصيد VIP XP: ${p.vipXp}'),
                  Text('انتهاء الدورة: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّلة'}'),
                ]),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('القائمة المختصرة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ActionChip(
                avatar: const Icon(Icons.workspace_premium_outlined),
                label: const Text('VIP'),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم ربط بيانات VIP. تفاصيل الامتيازات ضمن مرحلة VIP النهائية.'))),
              ),
              ActionChip(
                avatar: const Icon(Icons.inventory_2_outlined),
                label: const Text('الحقيبة'),
                onPressed: () => Navigator.of(context).pop('bag'),
              ),
              const Chip(avatar: Icon(Icons.stars_outlined), label: Text('Noble - قيد التجهيز')),
              const Chip(avatar: Icon(Icons.sports_esports_outlined), label: Text('الألعاب غير مفعّلة')),
            ]),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('آخر حركات المحفظة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            if (p.recentLedger.isEmpty)
              const Text('لا توجد حركات مسجلة بعد.', style: TextStyle(color: Colors.white70)),
            ...p.recentLedger.map((entry) => Card(
              color: const Color(0xFF231D2D),
              child: ListTile(
                title: Text((entry['kind'] ?? 'حركة محفظة').toString()),
                subtitle: Text((entry['created_at'] ?? '').toString()),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${entry['coin_delta'] ?? 0} كوينز'),
                  Text('${entry['egp_delta'] ?? 0} ج.م', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
            )),
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'بوابة الشحن وتبادل العملات مؤجلان للمرحلة النهائية، والألعاب تظل مغلقة حتى اعتماد التراخيص.',
                style: TextStyle(color: Colors.white54, height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final pages = const [DiscoverScreen(), BagScreen(), AccountScreen()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('غزالة'),
        actions: [
          IconButton(
            tooltip: 'المحفظة والقائمة',
            onPressed: () async {
              final destination = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => const WalletScreen()),
              );
              if (destination == 'bag' && mounted) setState(() => selected = 1);
            },
            icon: const Icon(Icons.account_balance_wallet_outlined),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => Supabase.instance.client.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (value) => setState(() => selected = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'اكتشف'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'الحقيبة'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'حسابي'),
        ],
      ),
    );
  }
}

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> rooms = [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); loadRooms(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> loadRooms() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await Supabase.instance.client.from('rooms')
        .select('id,room_code,title,description,room_image_url,room_mode,max_seats,created_at')
        .eq('status', 'live').eq('visibility', 'public').eq('room_mode', 'voice')
        .order('created_at', ascending: false).limit(50);
      rooms = (result as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) { error = 'تعذر تحميل الغرف الصوتية حاليًا.'; }
    finally { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final term = search.text.trim().toLowerCase();
    final visible = rooms.where((r) =>
      term.isEmpty || '${r['title'] ?? ''} ${r['description'] ?? ''} ${r['room_code'] ?? ''}'.toLowerCase().contains(term)
    ).toList();
    return RefreshIndicator(
      onRefresh: loadRooms,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
            borderRadius: BorderRadius.circular(22)),
          child: const Row(children: [
            Icon(Icons.graphic_eq_rounded, size: 38, color: Color(0xFFE4C7FF)),
            SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('الغرف الصوتية', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text('اكتشف الغرف العامة المباشرة', style: TextStyle(color: Colors.white70)),
            ])),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(controller: search, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'ابحث باسم الغرفة أو رقمها',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.text.isEmpty ? null : IconButton(
              onPressed: () { search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
            filled: true, fillColor: const Color(0xFF231D2D),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
        const SizedBox(height: 12),
        Text('${visible.length} غرفة مباشرة', style: const TextStyle(color: Colors.white70)),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(36), child: CircularProgressIndicator())),
        if (!loading && error != null) Center(child: Column(children: [
          Text(error!, textAlign: TextAlign.center),
          TextButton(onPressed: loadRooms, child: const Text('إعادة المحاولة')),
        ])),
        if (!loading && error == null && visible.isEmpty)
          const Padding(padding: EdgeInsets.all(36), child: Text('لا توجد غرف صوتية عامة مباشرة الآن.', textAlign: TextAlign.center)),
        if (!loading && error == null) ...visible.map((r) => _RoomCard(
          room: r,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoomInfoScreen(room: r))),
        )),
      ]),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Map<String, dynamic> room;
  final VoidCallback onTap;
  const _RoomCard({required this.room, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    return Card(
      color: const Color(0xFF231D2D), margin: const EdgeInsets.only(bottom: 12), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Row(children: [
        SizedBox(width: 104, height: 112, child: url.isEmpty
          ? const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF)))
          : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) =>
              const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF))))),
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((room['title'] ?? 'غرفة صوتية').toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 5),
          Text((room['description'] ?? 'غرفة صوتية مباشرة').toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text('● مباشر • ${room['max_seats'] ?? 0} مقعد', style: const TextStyle(color: Color(0xFFD7B5FF), fontSize: 11)),
        ]))),
        const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.arrow_forward_ios, size: 13, color: Colors.white60)),
      ])),
    );
  }
}

class RoomInfoScreen extends StatelessWidget {
  final Map<String, dynamic> room;
  const RoomInfoScreen({super.key, required this.room});

  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    final roomId = room['id']?.toString() ?? '';
    final maxSeats = (room['max_seats'] as num?)?.toInt() ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('الغرفة الصوتية')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 210,
              child: url.isEmpty
                  ? const ColoredBox(
                      color: Color(0xFF352A42),
                      child: Icon(Icons.graphic_eq, size: 70),
                    )
                  : Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                        color: Color(0xFF352A42),
                        child: Icon(Icons.graphic_eq, size: 70),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            (room['title'] ?? 'غرفة صوتية').toString(),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            (room['description'] ?? 'لا يوجد وصف للغرفة.').toString(),
            style: const TextStyle(color: Colors.white70, height: 1.6),
          ),
          ListTile(
            leading: const Icon(Icons.confirmation_number_outlined),
            title: const Text('رقم الغرفة'),
            subtitle: Text((room['room_code'] ?? '—').toString()),
          ),
          ListTile(
            leading: const Icon(Icons.event_seat_outlined),
            title: const Text('سعة المقاعد'),
            subtitle: Text('$maxSeats مقعد'),
          ),
          const SizedBox(height: 8),
          const Text(
            'المقاعد والحضور',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (roomId.isNotEmpty)
            RoomSeatBoard(roomId: roomId, seatCapacity: maxSeats)
          else
            const Text('معرّف الغرفة غير متاح لعرض المقاعد.'),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'تحديث المقاعد مباشر من قاعدة البيانات. الانضمام الصوتي وأدوات الغرفة ستُربط بمسارات الصلاحيات المعتمدة قبل تفعيلها.',
              style: TextStyle(color: Colors.white60, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class RoomSeatBoard extends StatefulWidget {
  final String roomId;
  final int seatCapacity;

  const RoomSeatBoard({
    super.key,
    required this.roomId,
    required this.seatCapacity,
  });

  @override
  State<RoomSeatBoard> createState() => _RoomSeatBoardState();
}

class _RoomSeatBoardState extends State<RoomSeatBoard> {
  late final Stream<List<Map<String, dynamic>>> _seatStream;

  @override
  void initState() {
    super.initState();
    _seatStream = Supabase.instance.client
        .from('room_seats')
        .stream(primaryKey: ['room_id', 'seat_no'])
        .eq('room_id', widget.roomId);
  }

  Future<Map<String, Map<String, dynamic>>> _loadSeatProfiles(
    List<Map<String, dynamic>> seats,
  ) async {
    final ids = seats
        .map((seat) => seat['user_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return {};
    final rows = await Supabase.instance.client
        .from('profiles')
        .select('id,display_name,avatar_url,vip_level')
        .inFilter('id', ids);
    return {
      for (final row in rows)
        (row['id'] ?? '').toString(): Map<String, dynamic>.from(row as Map),
    };
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _seatStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'تعذر تحميل المقاعد حاليًا.',
            style: TextStyle(color: Colors.white70),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final seats = snapshot.data!;
        final profilesFuture = _loadSeatProfiles(seats);
        return FutureBuilder<Map<String, Map<String, dynamic>>>(
          future: profilesFuture,
          builder: (context, profilesSnapshot) {
            if (profilesSnapshot.hasError) {
              return const Text(
                'تعذر تحميل بيانات أصحاب المقاعد.',
                style: TextStyle(color: Colors.white70),
              );
            }
            if (!profilesSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final profiles = profilesSnapshot.data!;
            final byNumber = <int, Map<String, dynamic>>{
              for (final seat in seats)
                (seat['seat_no'] as num).toInt(): seat,
            };
            final count = widget.seatCapacity.clamp(0, 30);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${seats.where((seat) => seat['user_id'] != null).length} / $count مشغول',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: count,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                    childAspectRatio: 0.92,
                  ),
                  itemBuilder: (context, index) {
                    final seat = byNumber[index + 1];
                    final userId = seat?['user_id']?.toString();
                    final profile = userId == null ? null : profiles[userId];
                    final name = profile?['display_name']?.toString() ?? 'مقعد فارغ';
                    final avatar = profile?['avatar_url']?.toString() ?? '';
                    final vip = (profile?['vip_level'] as num?)?.toInt() ?? 0;
                    final occupied = userId != null;
                    final muted = seat?['is_muted'] == true;
                    final locked = seat?['is_locked'] == true;
                    return Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF231D2D),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: occupied
                              ? const Color(0xFFB78BFF)
                              : Colors.white12,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundImage: avatar.isEmpty
                                ? null
                                : NetworkImage(avatar),
                            child: avatar.isEmpty
                                ? Icon(
                                    locked
                                        ? Icons.lock_outline
                                        : Icons.person_outline,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10),
                          ),
                          if (vip > 0)
                            Text(
                              'VIP $vip',
                              style: const TextStyle(
                                fontSize: 9,
                                color: Color(0xFFE4C7FF),
                              ),
                            ),
                          if (occupied && muted)
                            const Icon(Icons.mic_off, size: 13),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
}


class GiftBannerOverlay extends StatelessWidget {
  final String senderName;
  final String receiverName;
  final String giftText;
  final String vipLabel;
  final String avatarUrl;
  final String giftUrl;

  const GiftBannerOverlay({
    super.key,
    required this.senderName,
    required this.receiverName,
    required this.giftText,
    required this.vipLabel,
    required this.avatarUrl,
    required this.giftUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFFEC4899), Color(0xFFF59E0B)],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFF352A42),
          backgroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
          child: avatarUrl.isEmpty ? const Icon(Icons.person, size: 18) : null,
        ),
        const SizedBox(width: 8),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${vipLabel.isEmpty ? '' : '$vipLabel  '}$senderName  ←  $receiverName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            ),
            Text(giftText, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFFEF08A), fontSize: 11)),
          ],
        )),
        const SizedBox(width: 8),
        if (giftUrl.isEmpty)
          const Icon(Icons.card_giftcard, size: 34, color: Color(0xFFFEF08A))
        else
          Image.network(giftUrl, width: 34, height: 34, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, size: 30, color: Color(0xFFFEF08A))),
      ]),
    );
  }
}

class RoomToolsBottomSheet extends StatelessWidget {
  final void Function(String action) onAction;

  const RoomToolsBottomSheet({super.key, required this.onAction});

  static Future<void> show(
    BuildContext context, {
    required void Function(String action) onAction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoomToolsBottomSheet(onAction: onAction),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF1F1633),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(child: Container(
              width: 42, height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
            )),
            _sectionTitle('الترفيهية'),
            _grid([
              ('red_envelope', 'ظرف أحمر', Icons.card_giftcard, false),
              ('salute', 'تحية', Icons.celebration, false),
              ('pk', 'PK', Icons.sports_kabaddi, false),
              ('counter', 'عداد', Icons.shield, false),
              ('lottery', 'Lottery', Icons.grid_view, false),
              ('game_center', 'مركز الألعاب', Icons.sports_esports, false),
            ]),
            _sectionTitle('أدوات الإدارة'),
            _grid([
              ('sound_effect', 'مؤثر صوتي', Icons.graphic_eq, false),
              ('music', 'موسيقى', Icons.music_note, false),
              ('room_settings', 'إعدادات', Icons.tune, false),
              ('clear_chat', 'مسح الكتابة', Icons.cleaning_services, false),
              ('kick_logs', 'سجل الطرد', Icons.person_off, false),
              ('room_bg', 'خلفية', Icons.wallpaper, false),
              ('seat_count', 'عدد المقاعد', Icons.event_seat, true),
              ('lock_room', 'قفل الغرفة', Icons.lock, false),
            ]),
            _sectionTitle('أدوات أخرى'),
            _grid([
              ('mic_toggle', 'المايك', Icons.volume_up, false),
              ('share_room', 'مشاركة', Icons.share, false),
              ('visual_effect', 'مؤثر بصري', Icons.auto_awesome, false),
              ('more_tools', 'المزيد', Icons.more_horiz, false),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 10),
    child: Text(text, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
  );

  Widget _grid(List<(String, String, IconData, bool)> items) => Wrap(
    spacing: 14,
    runSpacing: 14,
    children: items.map((item) {
      final (action, label, icon, isNew) = item;
      return SizedBox(
        width: 72,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).pop();
            onAction(action);
          },
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(color: const Color(0xFF2E224A), borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white),
              ),
              if (isNew) Positioned(
                top: -6, right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFE11D48), borderRadius: BorderRadius.circular(10)),
                  child: const Text('جديد', style: TextStyle(color: Colors.white, fontSize: 10)),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11)),
          ]),
        ),
      );
    }).toList(),
  );
}

class RoomMicControlBar extends StatelessWidget {
  final bool isMuted;
  final bool isSeatLocked;
  final VoidCallback onLockSeat;
  final VoidCallback onMuteToggle;
  final VoidCallback onInvite;
  final VoidCallback onLeaveSeat;

  const RoomMicControlBar({
    super.key,
    required this.isMuted,
    required this.isSeatLocked,
    required this.onLockSeat,
    required this.onMuteToggle,
    required this.onInvite,
    required this.onLeaveSeat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: const BoxDecoration(
        color: Color(0xFF241A3B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _button(isSeatLocked ? 'فتح المقعد' : 'قفل المقعد',
            isSeatLocked ? Icons.lock_open : Icons.lock, onLockSeat),
          _button(isMuted ? 'إلغاء الميوت' : 'ميوت',
            isMuted ? Icons.mic : Icons.mic_off, onMuteToggle),
          _button('دعوة', Icons.mail_outline, onInvite),
          _button('مغادرة المقعد', Icons.chair_alt, onLeaveSeat),
        ],
      ),
    );
  }

  Widget _button(String label, IconData icon, VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(color: const Color(0xFF362857), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ]),
    ),
  );
}

class ProfileCosmeticsPayload {
  final String userId;
  final String displayName;
  final String userCodeId;
  final String? country;
  final int followersCount;
  final String bio;
  final String? gender;
  final int? age;
  final int vipLevel;
  final int? nobleLevel;
  final bool isHost;
  final String? frameUrl;
  final String? profileBgUrl;
  final String? activeTitleLabel;
  final List<String> badgesShowcase;
  final List<Map<String, dynamic>> giftWall;
  final String? relationship;
  final String? avatarUrl;
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final DateTime? vipExpiresAt;

  const ProfileCosmeticsPayload({
    required this.userId,
    required this.displayName,
    required this.userCodeId,
    required this.country,
    required this.followersCount,
    required this.bio,
    required this.gender,
    required this.age,
    required this.vipLevel,
    required this.nobleLevel,
    required this.isHost,
    required this.frameUrl,
    required this.profileBgUrl,
    required this.activeTitleLabel,
    required this.badgesShowcase,
    required this.giftWall,
    required this.relationship,
    required this.avatarUrl,
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipExpiresAt,
  });
}

class ProfileHeaderCard extends StatelessWidget {
  final String name;
  final String idText;
  final String country;
  final int followers;
  final String bio;
  final String? avatarUrl;
  final String? frameUrl;
  final int vipLevel;
  final String? titleLabel;
  final List<String> badges;

  const ProfileHeaderCard({
    super.key,
    required this.name,
    required this.idText,
    required this.country,
    required this.followers,
    required this.bio,
    required this.avatarUrl,
    required this.frameUrl,
    required this.vipLevel,
    required this.titleLabel,
    required this.badges,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF49315F), Color(0xFF231D2D)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Stack(alignment: Alignment.center, children: [
          CircleAvatar(
            radius: 42,
            backgroundImage: avatarUrl == null || avatarUrl!.isEmpty
                ? null : NetworkImage(avatarUrl!),
            child: avatarUrl == null || avatarUrl!.isEmpty
                ? const Icon(Icons.person, size: 42) : null,
          ),
          if (frameUrl != null && frameUrl!.isNotEmpty)
            SizedBox(
              width: 104,
              height: 104,
              child: Image.network(frameUrl!, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
        ]),
        const SizedBox(height: 12),
        Text(name, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text('ID: $idText', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 5),
        Text('$country  •  $followers متابع',
          style: const TextStyle(color: Colors.white70, fontSize: 12)),
        if (vipLevel > 0) ...[
          const SizedBox(height: 8),
          Chip(
            avatar: const Icon(Icons.workspace_premium, size: 17),
            label: Text('VIP $vipLevel'),
          ),
        ],
        if (badges.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 5,
            children: badges.map((badge) => Chip(label: Text(badge))).toList(),
          ),
        ],
        if ((titleLabel ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(titleLabel!,
              style: const TextStyle(color: Color(0xFFE4C7FF))),
          ),
        if (bio.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(bio, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.6)),
          ),
      ]),
    );
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  ProfileCosmeticsPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض حسابك.');
      final profileRaw = await client.from('profiles')
        .select('id,display_name,account_code,country_code,bio,avatar_url,role,exp,level,is_verified')
        .eq('id', user.id).single();
      final profile = Map<String, dynamic>.from(profileRaw as Map);
      final summaryRaw = await client.rpc('ghazala_public_profile_summary',
        params: {'p_target_user_id': user.id});
      final summary = Map<String, dynamic>.from(summaryRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(vipRaw as Map);
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(walletRaw as Map);
      final equippedRaw = await client.rpc('ghazala_get_my_equipped_cosmetics');
      final equipped = (equippedRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final frameRows = equipped.where((e) => e['item_type'] == 'frame').toList();
      final frame = frameRows.isEmpty ? null : frameRows.first;
      final giftsRaw = await client.from('gift_events')
        .select('gift_id,quantity,total_coins,created_at')
        .eq('recipient_id', user.id)
        .order('created_at', ascending: false).limit(6);
      final gifts = (giftsRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final level = (summary['vip_level'] ?? vip['current_level'] ?? 0) as num;
      final badges = <String>[
        if (level > 0) 'VIP ${level.toInt()}',
        if (profile['is_verified'] == true) 'موثّق',
        if (summary['is_host'] == true) 'HOST',
      ];
      final titleCode = summary['vip_title_code']?.toString();
      final achievementRows = (summary['achievements'] as List? ?? [])
        .whereType<Map>().where((e) => e['title_ar'] != null).toList();
      final achievement = achievementRows.isEmpty
        ? null : Map<String, dynamic>.from(achievementRows.first);
      payload = ProfileCosmeticsPayload(
        userId: user.id,
        displayName: (profile['display_name'] ?? 'عضو غزالة').toString(),
        userCodeId: (profile['account_code'] ?? user.id.substring(0, 8)).toString(),
        country: profile['country_code']?.toString(),
        followersCount: (summary['followers_count'] as num?)?.toInt() ?? 0,
        bio: (profile['bio'] ?? '').toString(),
        gender: null,
        age: null,
        vipLevel: level.toInt(),
        nobleLevel: null,
        isHost: summary['is_host'] == true,
        frameUrl: frame?['asset_url']?.toString(),
        profileBgUrl: null,
        activeTitleLabel: titleCode == null ? achievement?['title_ar']?.toString() : 'لقب VIP ${level.toInt()}',
        badgesShowcase: badges,
        giftWall: gifts,
        relationship: null,
        avatarUrl: profile['avatar_url']?.toString(),
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadProfile,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (loading) const Padding(
            padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadProfile, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
            ProfileHeaderCard(
              name: p.displayName,
              idText: p.userCodeId,
              country: p.country ?? 'الدولة غير محددة',
              followers: p.followersCount,
              bio: p.bio,
              avatarUrl: p.avatarUrl,
              frameUrl: p.frameUrl,
              vipLevel: p.vipLevel,
              titleLabel: p.activeTitleLabel,
              badges: p.badgesShowcase,
            ),
            const SizedBox(height: 12),
            _AccountInfoCard(title: 'إحصائيات الحساب', rows: [
              'المتابعون: ${p.followersCount}',
              'الدولة: ${p.country ?? 'غير محددة'}',
              'مستوى VIP: ${p.vipLevel}',
              'رصيد VIP XP: ${p.vipXp}',
              'موعد انتهاء VIP: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّل'}',
            ]),
            _AccountInfoCard(title: 'المحفظة', rows: [
              'الكوينز: ${p.coinBalance}',
              'أرباح المضيف: ${p.hostEarningsEgp.toString()} ج.م',
            ]),
            _AccountInfoCard(title: 'حائط الهدايا', rows: p.giftWall.isEmpty
              ? ['لا توجد هدايا مستلمة بعد.']
              : p.giftWall.map((g) => 'هدية × ${g['quantity']} · ${g['total_coins']} كوينز').toList()),
          ],
        ],
      ),
    );
  }
}

class _AccountInfoCard extends StatelessWidget {
  final String title;
  final List<String> rows;
  const _AccountInfoCard({required this.title, required this.rows});
  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFF231D2D),
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...rows.map((row) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(row, style: const TextStyle(color: Colors.white70)),
        )),
      ]),
    ),
  );
}

class BagScreen extends StatefulWidget {
  const BagScreen({super.key});
  @override
  State<BagScreen> createState() => _BagScreenState();
}

class _BagScreenState extends State<BagScreen> {
  static const categories = <String, String>{
    'all': 'الكل',
    'frame': 'الإطارات',
    'bubble': 'فقاعات الدردشة',
    'entrance': 'الدخول والمركبات',
    'room_bg': 'خلفيات الغرف',
    'profile_bg': 'خلفيات الملف',
    'throne': 'العروش',
  };
  String category = 'all';
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadBag();
  }

  Future<void> loadBag() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await Supabase.instance.client.rpc('ghazala_get_my_inventory_v3');
      items = (result as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      error = 'تعذر تحميل الحقيبة. تحقق من تفعيل خدمة الحقيبة في قاعدة البيانات.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  bool matches(Map<String, dynamic> item) {
    if (category == 'all') return true;
    final type = item['item_type']?.toString() ?? '';
    if (category == 'entrance') return ['entrance', 'entrance_effect', 'vehicle'].contains(type);
    return type == category;
  }

  Future<void> equip(Map<String, dynamic> item) async {
    final id = item['inventory_id']?.toString();
    if (id == null) return;
    try {
      await Supabase.instance.client.rpc('ghazala_equip_inventory_item', params: {'p_inventory_id': id});
      await loadBag();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لم نتمكن من تفعيل العنصر.')),
      );
    }
  }

  Future<void> unequip(Map<String, dynamic> item) async {
    try {
      await Supabase.instance.client.rpc('ghazala_unequip_cosmetic',
        params: {'p_item_type': item['item_type']});
      await loadBag();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لم نتمكن من إزالة التفعيل.')),
      );
    }
  }

  String itemName(Map<String, dynamic> item) =>
      (item['name_ar'] ?? item['item_code'] ?? 'عنصر').toString();

  @override
  Widget build(BuildContext context) {
    final visible = items.where(matches).toList();
    final activeCount = items.where((e) => e['status'] == 'active').length;
    return RefreshIndicator(
      onRefresh: loadBag,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(children: [
              const Icon(Icons.inventory_2_rounded, size: 34, color: Color(0xFFE4C7FF)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('حقيبتي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text('$activeCount عنصر ساري', style: const TextStyle(color: Colors.white70)),
              ])),
            ]),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: categories.entries.map((entry) {
            final selected = category == entry.key;
            return ChoiceChip(label: Text(entry.value), selected: selected,
              onSelected: (_) => setState(() => category = entry.key));
          }).toList()),
          const SizedBox(height: 16),
          if (loading) const Center(child: Padding(
            padding: EdgeInsets.all(36), child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadBag, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && error == null && visible.isEmpty)
            const Padding(padding: EdgeInsets.all(36),
              child: Text('لا توجد عناصر في هذا القسم بعد.', textAlign: TextAlign.center)),).hasMatch(token)) {
      setState(() => error = 'أدخل رمز التحقق المكوّن من 6 أرقام.');
      return;
    }
    setState(() { loading = true; error = null; });
    try {
      if (usePhone) {
        await Supabase.instance.client.auth.verifyOTP(
          phone: value, token: token, type: OtpType.sms,
        );
      } else {
        await Supabase.instance.client.auth.verifyOTP(
          email: value, token: token, type: OtpType.email,
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'رمز التحقق غير صحيح أو انتهت صلاحيته.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    identifier.dispose();
    code.dispose();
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
                const Icon(Icons.graphic_eq_rounded, size: 76, color: Color(0xFFB78BFF)),
                const SizedBox(height: 12),
                const Text('غزالة', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
                const Text('مساحتك للصوت والتواصل', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 30),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('تسجيل الدخول'), icon: Icon(Icons.login)),
                    ButtonSegment(value: true, label: Text('إنشاء حساب'), icon: Icon(Icons.person_add_alt_1)),
                  ],
                  selected: {createAccount},
                  onSelectionChanged: loading || codeSent ? null : (v) => setState(() => createAccount = v.first),
                ),
                const SizedBox(height: 18),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('البريد الإلكتروني')),
                    ButtonSegment(value: true, label: Text('رقم الهاتف')),
                  ],
                  selected: {usePhone},
                  onSelectionChanged: loading || codeSent ? null : (v) => setState(() {
                    usePhone = v.first;
                    identifier.clear();
                    error = null;
                  }),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: identifier,
                  keyboardType: usePhone ? TextInputType.phone : TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: usePhone ? 'رقم الهاتف (+20...)' : 'البريد الإلكتروني',
                    border: const OutlineInputBorder(),
                  ),
                  enabled: !loading && !codeSent,
                ),
                if (codeSent) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: code,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'رمز التحقق',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                    enabled: !loading,
                  ),
                ],
                if (notice != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(notice!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB9E6C5))),
                ),
                if (error != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: loading ? null : (codeSent ? verifyCode : sendCode),
                    child: loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(codeSent ? 'تأكيد الرمز والدخول' : 'إرسال رمز التحقق'),
                  ),
                ),
                if (codeSent)
                  TextButton(
                    onPressed: loading ? null : () => setState(() {
                      codeSent = false;
                      code.clear();
                      notice = null;
                      error = null;
                    }),
                    child: const Text('تغيير البريد أو رقم الهاتف'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class WalletMenuPayload {
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final int vipLevel;
  final DateTime? vipExpiresAt;
  final List<Map<String, dynamic>> recentLedger;
  final Map<String, bool> shortcuts;

  const WalletMenuPayload({
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipLevel,
    required this.vipExpiresAt,
    required this.recentLedger,
    required this.shortcuts,
  });
}

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  WalletMenuPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadWallet();
  }

  Future<void> loadWallet() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض المحفظة.');
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(walletRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(vipRaw as Map);
      final ledgerRaw = await client.from('wallet_ledger')
        .select('kind,coin_delta,egp_delta,created_at,reference_type')
        .eq('user_id', user.id)
        .order('created_at', ascending: false).limit(10);
      final ledger = (ledgerRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      payload = WalletMenuPayload(
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipLevel: (vip['current_level'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
        recentLedger: ledger,
        shortcuts: const {
          'vip_center': true,
          'noble': false,
          'level': false,
          'group': false,
          'relationship': false,
          'store': false,
          'bag': true,
          'games': false,
          'ludo': false,
        },
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _amount(num value) => value.toString();

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadWallet,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('المحفظة والقائمة', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          if (loading) const Center(child: Padding(
            padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadWallet, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('رصيد الكوينز', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(p.coinBalance.toString(), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                const Divider(height: 24, color: Colors.white24),
                const Text('أرباح المضيف', style: TextStyle(color: Colors.white70)),
                Text('${_amount(p.hostEarningsEgp)} ج.م', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ]),
            ),
            Card(
              color: const Color(0xFF231D2D),
              margin: const EdgeInsets.only(top: 14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('مركز VIP', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('المستوى الحالي: ${p.vipLevel}'),
                  Text('رصيد VIP XP: ${p.vipXp}'),
                  Text('انتهاء الدورة: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّلة'}'),
                ]),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('القائمة المختصرة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ActionChip(
                avatar: const Icon(Icons.workspace_premium_outlined),
                label: const Text('VIP'),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم ربط بيانات VIP. تفاصيل الامتيازات ضمن مرحلة VIP النهائية.'))),
              ),
              ActionChip(
                avatar: const Icon(Icons.inventory_2_outlined),
                label: const Text('الحقيبة'),
                onPressed: () => Navigator.of(context).pop('bag'),
              ),
              const Chip(avatar: Icon(Icons.stars_outlined), label: Text('Noble - قيد التجهيز')),
              const Chip(avatar: Icon(Icons.sports_esports_outlined), label: Text('الألعاب غير مفعّلة')),
            ]),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('آخر حركات المحفظة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            if (p.recentLedger.isEmpty)
              const Text('لا توجد حركات مسجلة بعد.', style: TextStyle(color: Colors.white70)),
            ...p.recentLedger.map((entry) => Card(
              color: const Color(0xFF231D2D),
              child: ListTile(
                title: Text((entry['kind'] ?? 'حركة محفظة').toString()),
                subtitle: Text((entry['created_at'] ?? '').toString()),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${entry['coin_delta'] ?? 0} كوينز'),
                  Text('${entry['egp_delta'] ?? 0} ج.م', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
            )),
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'بوابة الشحن وتبادل العملات مؤجلان للمرحلة النهائية، والألعاب تظل مغلقة حتى اعتماد التراخيص.',
                style: TextStyle(color: Colors.white54, height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final pages = const [DiscoverScreen(), BagScreen(), AccountScreen()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('غزالة'),
        actions: [
          IconButton(
            tooltip: 'المحفظة والقائمة',
            onPressed: () async {
              final destination = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => const WalletScreen()),
              );
              if (destination == 'bag' && mounted) setState(() => selected = 1);
            },
            icon: const Icon(Icons.account_balance_wallet_outlined),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => Supabase.instance.client.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (value) => setState(() => selected = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'اكتشف'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'الحقيبة'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'حسابي'),
        ],
      ),
    );
  }
}

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> rooms = [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); loadRooms(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> loadRooms() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await Supabase.instance.client.from('rooms')
        .select('id,room_code,title,description,room_image_url,room_mode,max_seats,created_at')
        .eq('status', 'live').eq('visibility', 'public').eq('room_mode', 'voice')
        .order('created_at', ascending: false).limit(50);
      rooms = (result as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) { error = 'تعذر تحميل الغرف الصوتية حاليًا.'; }
    finally { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final term = search.text.trim().toLowerCase();
    final visible = rooms.where((r) =>
      term.isEmpty || '${r['title'] ?? ''} ${r['description'] ?? ''} ${r['room_code'] ?? ''}'.toLowerCase().contains(term)
    ).toList();
    return RefreshIndicator(
      onRefresh: loadRooms,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
            borderRadius: BorderRadius.circular(22)),
          child: const Row(children: [
            Icon(Icons.graphic_eq_rounded, size: 38, color: Color(0xFFE4C7FF)),
            SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('الغرف الصوتية', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text('اكتشف الغرف العامة المباشرة', style: TextStyle(color: Colors.white70)),
            ])),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(controller: search, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'ابحث باسم الغرفة أو رقمها',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.text.isEmpty ? null : IconButton(
              onPressed: () { search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
            filled: true, fillColor: const Color(0xFF231D2D),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
        const SizedBox(height: 12),
        Text('${visible.length} غرفة مباشرة', style: const TextStyle(color: Colors.white70)),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(36), child: CircularProgressIndicator())),
        if (!loading && error != null) Center(child: Column(children: [
          Text(error!, textAlign: TextAlign.center),
          TextButton(onPressed: loadRooms, child: const Text('إعادة المحاولة')),
        ])),
        if (!loading && error == null && visible.isEmpty)
          const Padding(padding: EdgeInsets.all(36), child: Text('لا توجد غرف صوتية عامة مباشرة الآن.', textAlign: TextAlign.center)),
        if (!loading && error == null) ...visible.map((r) => _RoomCard(
          room: r,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoomInfoScreen(room: r))),
        )),
      ]),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Map<String, dynamic> room;
  final VoidCallback onTap;
  const _RoomCard({required this.room, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    return Card(
      color: const Color(0xFF231D2D), margin: const EdgeInsets.only(bottom: 12), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Row(children: [
        SizedBox(width: 104, height: 112, child: url.isEmpty
          ? const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF)))
          : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) =>
              const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF))))),
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((room['title'] ?? 'غرفة صوتية').toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 5),
          Text((room['description'] ?? 'غرفة صوتية مباشرة').toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text('● مباشر • ${room['max_seats'] ?? 0} مقعد', style: const TextStyle(color: Color(0xFFD7B5FF), fontSize: 11)),
        ]))),
        const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.arrow_forward_ios, size: 13, color: Colors.white60)),
      ])),
    );
  }
}

class RoomInfoScreen extends StatelessWidget {
  final Map<String, dynamic> room;
  const RoomInfoScreen({super.key, required this.room});

  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    final roomId = room['id']?.toString() ?? '';
    final maxSeats = (room['max_seats'] as num?)?.toInt() ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('الغرفة الصوتية')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 210,
              child: url.isEmpty
                  ? const ColoredBox(
                      color: Color(0xFF352A42),
                      child: Icon(Icons.graphic_eq, size: 70),
                    )
                  : Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                        color: Color(0xFF352A42),
                        child: Icon(Icons.graphic_eq, size: 70),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            (room['title'] ?? 'غرفة صوتية').toString(),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            (room['description'] ?? 'لا يوجد وصف للغرفة.').toString(),
            style: const TextStyle(color: Colors.white70, height: 1.6),
          ),
          ListTile(
            leading: const Icon(Icons.confirmation_number_outlined),
            title: const Text('رقم الغرفة'),
            subtitle: Text((room['room_code'] ?? '—').toString()),
          ),
          ListTile(
            leading: const Icon(Icons.event_seat_outlined),
            title: const Text('سعة المقاعد'),
            subtitle: Text('$maxSeats مقعد'),
          ),
          const SizedBox(height: 8),
          const Text(
            'المقاعد والحضور',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (roomId.isNotEmpty)
            RoomSeatBoard(roomId: roomId, seatCapacity: maxSeats)
          else
            const Text('معرّف الغرفة غير متاح لعرض المقاعد.'),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'تحديث المقاعد مباشر من قاعدة البيانات. الانضمام الصوتي وأدوات الغرفة ستُربط بمسارات الصلاحيات المعتمدة قبل تفعيلها.',
              style: TextStyle(color: Colors.white60, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class RoomSeatBoard extends StatefulWidget {
  final String roomId;
  final int seatCapacity;

  const RoomSeatBoard({
    super.key,
    required this.roomId,
    required this.seatCapacity,
  });

  @override
  State<RoomSeatBoard> createState() => _RoomSeatBoardState();
}

class _RoomSeatBoardState extends State<RoomSeatBoard> {
  late final Stream<List<Map<String, dynamic>>> _seatStream;

  @override
  void initState() {
    super.initState();
    _seatStream = Supabase.instance.client
        .from('room_seats')
        .stream(primaryKey: ['room_id', 'seat_no'])
        .eq('room_id', widget.roomId);
  }

  Future<Map<String, Map<String, dynamic>>> _loadSeatProfiles(
    List<Map<String, dynamic>> seats,
  ) async {
    final ids = seats
        .map((seat) => seat['user_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return {};
    final rows = await Supabase.instance.client
        .from('profiles')
        .select('id,display_name,avatar_url,vip_level')
        .inFilter('id', ids);
    return {
      for (final row in rows)
        (row['id'] ?? '').toString(): Map<String, dynamic>.from(row as Map),
    };
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _seatStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'تعذر تحميل المقاعد حاليًا.',
            style: TextStyle(color: Colors.white70),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final seats = snapshot.data!;
        final profilesFuture = _loadSeatProfiles(seats);
        return FutureBuilder<Map<String, Map<String, dynamic>>>(
          future: profilesFuture,
          builder: (context, profilesSnapshot) {
            if (profilesSnapshot.hasError) {
              return const Text(
                'تعذر تحميل بيانات أصحاب المقاعد.',
                style: TextStyle(color: Colors.white70),
              );
            }
            if (!profilesSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final profiles = profilesSnapshot.data!;
            final byNumber = <int, Map<String, dynamic>>{
              for (final seat in seats)
                (seat['seat_no'] as num).toInt(): seat,
            };
            final count = widget.seatCapacity.clamp(0, 30);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${seats.where((seat) => seat['user_id'] != null).length} / $count مشغول',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: count,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                    childAspectRatio: 0.92,
                  ),
                  itemBuilder: (context, index) {
                    final seat = byNumber[index + 1];
                    final userId = seat?['user_id']?.toString();
                    final profile = userId == null ? null : profiles[userId];
                    final name = profile?['display_name']?.toString() ?? 'مقعد فارغ';
                    final avatar = profile?['avatar_url']?.toString() ?? '';
                    final vip = (profile?['vip_level'] as num?)?.toInt() ?? 0;
                    final occupied = userId != null;
                    final muted = seat?['is_muted'] == true;
                    final locked = seat?['is_locked'] == true;
                    return Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF231D2D),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: occupied
                              ? const Color(0xFFB78BFF)
                              : Colors.white12,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundImage: avatar.isEmpty
                                ? null
                                : NetworkImage(avatar),
                            child: avatar.isEmpty
                                ? Icon(
                                    locked
                                        ? Icons.lock_outline
                                        : Icons.person_outline,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10),
                          ),
                          if (vip > 0)
                            Text(
                              'VIP $vip',
                              style: const TextStyle(
                                fontSize: 9,
                                color: Color(0xFFE4C7FF),
                              ),
                            ),
                          if (occupied && muted)
                            const Icon(Icons.mic_off, size: 13),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
}


class GiftBannerOverlay extends StatelessWidget {
  final String senderName;
  final String receiverName;
  final String giftText;
  final String vipLabel;
  final String avatarUrl;
  final String giftUrl;

  const GiftBannerOverlay({
    super.key,
    required this.senderName,
    required this.receiverName,
    required this.giftText,
    required this.vipLabel,
    required this.avatarUrl,
    required this.giftUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFFEC4899), Color(0xFFF59E0B)],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFF352A42),
          backgroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
          child: avatarUrl.isEmpty ? const Icon(Icons.person, size: 18) : null,
        ),
        const SizedBox(width: 8),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${vipLabel.isEmpty ? '' : '$vipLabel  '}$senderName  ←  $receiverName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            ),
            Text(giftText, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFFEF08A), fontSize: 11)),
          ],
        )),
        const SizedBox(width: 8),
        if (giftUrl.isEmpty)
          const Icon(Icons.card_giftcard, size: 34, color: Color(0xFFFEF08A))
        else
          Image.network(giftUrl, width: 34, height: 34, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, size: 30, color: Color(0xFFFEF08A))),
      ]),
    );
  }
}

class RoomToolsBottomSheet extends StatelessWidget {
  final void Function(String action) onAction;

  const RoomToolsBottomSheet({super.key, required this.onAction});

  static Future<void> show(
    BuildContext context, {
    required void Function(String action) onAction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoomToolsBottomSheet(onAction: onAction),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF1F1633),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(child: Container(
              width: 42, height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
            )),
            _sectionTitle('الترفيهية'),
            _grid([
              ('red_envelope', 'ظرف أحمر', Icons.card_giftcard, false),
              ('salute', 'تحية', Icons.celebration, false),
              ('pk', 'PK', Icons.sports_kabaddi, false),
              ('counter', 'عداد', Icons.shield, false),
              ('lottery', 'Lottery', Icons.grid_view, false),
              ('game_center', 'مركز الألعاب', Icons.sports_esports, false),
            ]),
            _sectionTitle('أدوات الإدارة'),
            _grid([
              ('sound_effect', 'مؤثر صوتي', Icons.graphic_eq, false),
              ('music', 'موسيقى', Icons.music_note, false),
              ('room_settings', 'إعدادات', Icons.tune, false),
              ('clear_chat', 'مسح الكتابة', Icons.cleaning_services, false),
              ('kick_logs', 'سجل الطرد', Icons.person_off, false),
              ('room_bg', 'خلفية', Icons.wallpaper, false),
              ('seat_count', 'عدد المقاعد', Icons.event_seat, true),
              ('lock_room', 'قفل الغرفة', Icons.lock, false),
            ]),
            _sectionTitle('أدوات أخرى'),
            _grid([
              ('mic_toggle', 'المايك', Icons.volume_up, false),
              ('share_room', 'مشاركة', Icons.share, false),
              ('visual_effect', 'مؤثر بصري', Icons.auto_awesome, false),
              ('more_tools', 'المزيد', Icons.more_horiz, false),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 10),
    child: Text(text, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
  );

  Widget _grid(List<(String, String, IconData, bool)> items) => Wrap(
    spacing: 14,
    runSpacing: 14,
    children: items.map((item) {
      final (action, label, icon, isNew) = item;
      return SizedBox(
        width: 72,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).pop();
            onAction(action);
          },
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(color: const Color(0xFF2E224A), borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white),
              ),
              if (isNew) Positioned(
                top: -6, right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFE11D48), borderRadius: BorderRadius.circular(10)),
                  child: const Text('جديد', style: TextStyle(color: Colors.white, fontSize: 10)),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11)),
          ]),
        ),
      );
    }).toList(),
  );
}

class RoomMicControlBar extends StatelessWidget {
  final bool isMuted;
  final bool isSeatLocked;
  final VoidCallback onLockSeat;
  final VoidCallback onMuteToggle;
  final VoidCallback onInvite;
  final VoidCallback onLeaveSeat;

  const RoomMicControlBar({
    super.key,
    required this.isMuted,
    required this.isSeatLocked,
    required this.onLockSeat,
    required this.onMuteToggle,
    required this.onInvite,
    required this.onLeaveSeat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: const BoxDecoration(
        color: Color(0xFF241A3B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _button(isSeatLocked ? 'فتح المقعد' : 'قفل المقعد',
            isSeatLocked ? Icons.lock_open : Icons.lock, onLockSeat),
          _button(isMuted ? 'إلغاء الميوت' : 'ميوت',
            isMuted ? Icons.mic : Icons.mic_off, onMuteToggle),
          _button('دعوة', Icons.mail_outline, onInvite),
          _button('مغادرة المقعد', Icons.chair_alt, onLeaveSeat),
        ],
      ),
    );
  }

  Widget _button(String label, IconData icon, VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(color: const Color(0xFF362857), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ]),
    ),
  );
}

class ProfileCosmeticsPayload {
  final String userId;
  final String displayName;
  final String userCodeId;
  final String? country;
  final int followersCount;
  final String bio;
  final String? gender;
  final int? age;
  final int vipLevel;
  final int? nobleLevel;
  final bool isHost;
  final String? frameUrl;
  final String? profileBgUrl;
  final String? activeTitleLabel;
  final List<String> badgesShowcase;
  final List<Map<String, dynamic>> giftWall;
  final String? relationship;
  final String? avatarUrl;
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final DateTime? vipExpiresAt;

  const ProfileCosmeticsPayload({
    required this.userId,
    required this.displayName,
    required this.userCodeId,
    required this.country,
    required this.followersCount,
    required this.bio,
    required this.gender,
    required this.age,
    required this.vipLevel,
    required this.nobleLevel,
    required this.isHost,
    required this.frameUrl,
    required this.profileBgUrl,
    required this.activeTitleLabel,
    required this.badgesShowcase,
    required this.giftWall,
    required this.relationship,
    required this.avatarUrl,
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipExpiresAt,
  });
}

class ProfileHeaderCard extends StatelessWidget {
  final String name;
  final String idText;
  final String country;
  final int followers;
  final String bio;
  final String? avatarUrl;
  final String? frameUrl;
  final int vipLevel;
  final String? titleLabel;
  final List<String> badges;

  const ProfileHeaderCard({
    super.key,
    required this.name,
    required this.idText,
    required this.country,
    required this.followers,
    required this.bio,
    required this.avatarUrl,
    required this.frameUrl,
    required this.vipLevel,
    required this.titleLabel,
    required this.badges,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF49315F), Color(0xFF231D2D)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Stack(alignment: Alignment.center, children: [
          CircleAvatar(
            radius: 42,
            backgroundImage: avatarUrl == null || avatarUrl!.isEmpty
                ? null : NetworkImage(avatarUrl!),
            child: avatarUrl == null || avatarUrl!.isEmpty
                ? const Icon(Icons.person, size: 42) : null,
          ),
          if (frameUrl != null && frameUrl!.isNotEmpty)
            SizedBox(
              width: 104,
              height: 104,
              child: Image.network(frameUrl!, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
        ]),
        const SizedBox(height: 12),
        Text(name, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text('ID: $idText', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 5),
        Text('$country  •  $followers متابع',
          style: const TextStyle(color: Colors.white70, fontSize: 12)),
        if (vipLevel > 0) ...[
          const SizedBox(height: 8),
          Chip(
            avatar: const Icon(Icons.workspace_premium, size: 17),
            label: Text('VIP $vipLevel'),
          ),
        ],
        if (badges.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 5,
            children: badges.map((badge) => Chip(label: Text(badge))).toList(),
          ),
        ],
        if ((titleLabel ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(titleLabel!,
              style: const TextStyle(color: Color(0xFFE4C7FF))),
          ),
        if (bio.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(bio, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.6)),
          ),
      ]),
    );
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  ProfileCosmeticsPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض حسابك.');
      final profileRaw = await client.from('profiles')
        .select('id,display_name,account_code,country_code,bio,avatar_url,role,exp,level,is_verified')
        .eq('id', user.id).single();
      final profile = Map<String, dynamic>.from(profileRaw as Map);
      final summaryRaw = await client.rpc('ghazala_public_profile_summary',
        params: {'p_target_user_id': user.id});
      final summary = Map<String, dynamic>.from(summaryRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(vipRaw as Map);
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(walletRaw as Map);
      final equippedRaw = await client.rpc('ghazala_get_my_equipped_cosmetics');
      final equipped = (equippedRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final frameRows = equipped.where((e) => e['item_type'] == 'frame').toList();
      final frame = frameRows.isEmpty ? null : frameRows.first;
      final giftsRaw = await client.from('gift_events')
        .select('gift_id,quantity,total_coins,created_at')
        .eq('recipient_id', user.id)
        .order('created_at', ascending: false).limit(6);
      final gifts = (giftsRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final level = (summary['vip_level'] ?? vip['current_level'] ?? 0) as num;
      final badges = <String>[
        if (level > 0) 'VIP ${level.toInt()}',
        if (profile['is_verified'] == true) 'موثّق',
        if (summary['is_host'] == true) 'HOST',
      ];
      final titleCode = summary['vip_title_code']?.toString();
      final achievementRows = (summary['achievements'] as List? ?? [])
        .whereType<Map>().where((e) => e['title_ar'] != null).toList();
      final achievement = achievementRows.isEmpty
        ? null : Map<String, dynamic>.from(achievementRows.first);
      payload = ProfileCosmeticsPayload(
        userId: user.id,
        displayName: (profile['display_name'] ?? 'عضو غزالة').toString(),
        userCodeId: (profile['account_code'] ?? user.id.substring(0, 8)).toString(),
        country: profile['country_code']?.toString(),
        followersCount: (summary['followers_count'] as num?)?.toInt() ?? 0,
        bio: (profile['bio'] ?? '').toString(),
        gender: null,
        age: null,
        vipLevel: level.toInt(),
        nobleLevel: null,
        isHost: summary['is_host'] == true,
        frameUrl: frame?['asset_url']?.toString(),
        profileBgUrl: null,
        activeTitleLabel: titleCode == null ? achievement?['title_ar']?.toString() : 'لقب VIP ${level.toInt()}',
        badgesShowcase: badges,
        giftWall: gifts,
        relationship: null,
        avatarUrl: profile['avatar_url']?.toString(),
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadProfile,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (loading) const Padding(
            padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadProfile, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
            ProfileHeaderCard(
              name: p.displayName,
              idText: p.userCodeId,
              country: p.country ?? 'الدولة غير محددة',
              followers: p.followersCount,
              bio: p.bio,
              avatarUrl: p.avatarUrl,
              frameUrl: p.frameUrl,
              vipLevel: p.vipLevel,
              titleLabel: p.activeTitleLabel,
              badges: p.badgesShowcase,
            ),
            const SizedBox(height: 12),
            _AccountInfoCard(title: 'إحصائيات الحساب', rows: [
              'المتابعون: ${p.followersCount}',
              'الدولة: ${p.country ?? 'غير محددة'}',
              'مستوى VIP: ${p.vipLevel}',
              'رصيد VIP XP: ${p.vipXp}',
              'موعد انتهاء VIP: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّل'}',
            ]),
            _AccountInfoCard(title: 'المحفظة', rows: [
              'الكوينز: ${p.coinBalance}',
              'أرباح المضيف: ${p.hostEarningsEgp.toString()} ج.م',
            ]),
            _AccountInfoCard(title: 'حائط الهدايا', rows: p.giftWall.isEmpty
              ? ['لا توجد هدايا مستلمة بعد.']
              : p.giftWall.map((g) => 'هدية × ${g['quantity']} · ${g['total_coins']} كوينز').toList()),
          ],
        ],
      ),
    );
  }
}

class _AccountInfoCard extends StatelessWidget {
  final String title;
  final List<String> rows;
  const _AccountInfoCard({required this.title, required this.rows});
  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFF231D2D),
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...rows.map((row) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(row, style: const TextStyle(color: Colors.white70)),
        )),
      ]),
    ),
  );
}

class BagScreen extends StatefulWidget {
  const BagScreen({super.key});
  @override
  State<BagScreen> createState() => _BagScreenState();
}

class _BagScreenState extends State<BagScreen> {
  static const categories = <String, String>{
    'all': 'الكل',
    'frame': 'الإطارات',
    'bubble': 'فقاعات الدردشة',
    'entrance': 'الدخول والمركبات',
    'room_bg': 'خلفيات الغرف',
    'profile_bg': 'خلفيات الملف',
    'throne': 'العروش',
  };
  String category = 'all';
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadBag();
  }

  Future<void> loadBag() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await Supabase.instance.client.rpc('ghazala_get_my_inventory_v3');
      items = (result as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      error = 'تعذر تحميل الحقيبة. تحقق من تفعيل خدمة الحقيبة في قاعدة البيانات.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  bool matches(Map<String, dynamic> item) {
    if (category == 'all') return true;
    final type = item['item_type']?.toString() ?? '';
    if (category == 'entrance') return ['entrance', 'entrance_effect', 'vehicle'].contains(type);
    return type == category;
  }

  Future<void> equip(Map<String, dynamic> item) async {
    final id = item['inventory_id']?.toString();
    if (id == null) return;
    try {
      await Supabase.instance.client.rpc('ghazala_equip_inventory_item', params: {'p_inventory_id': id});
      await loadBag();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لم نتمكن من تفعيل العنصر.')),
      );
    }
  }

  Future<void> unequip(Map<String, dynamic> item) async {
    try {
      await Supabase.instance.client.rpc('ghazala_unequip_cosmetic',
        params: {'p_item_type': item['item_type']});
      await loadBag();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لم نتمكن من إزالة التفعيل.')),
      );
    }
  }

  String itemName(Map<String, dynamic> item) =>
      (item['name_ar'] ?? item['item_code'] ?? 'عنصر').toString();

  @override
  Widget build(BuildContext context) {
    final visible = items.where(matches).toList();
    final activeCount = items.where((e) => e['status'] == 'active').length;
    return RefreshIndicator(
      onRefresh: loadBag,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(children: [
              const Icon(Icons.inventory_2_rounded, size: 34, color: Color(0xFFE4C7FF)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('حقيبتي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text('$activeCount عنصر ساري', style: const TextStyle(color: Colors.white70)),
              ])),
            ]),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: categories.entries.map((entry) {
            final selected = category == entry.key;
            return ChoiceChip(label: Text(entry.value), selected: selected,
              onSelected: (_) => setState(() => category = entry.key));
          }).toList()),
          const SizedBox(height: 16),
          if (loading) const Center(child: Padding(
            padding: EdgeInsets.all(36), child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadBag, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && error == null && visible.isEmpty)
            const Padding(padding: EdgeInsets.all(36),
              child: Text('لا توجد عناصر في هذا القسم بعد.', textAlign: TextAlign.center)),).hasMatch(value)) {
      setState(() => error = 'اكتب رقم الهاتف بالصيغة الدولية، مثال: +2010xxxxxxxx.');
      return;
    }
    setState(() { loading = true; error = null; notice = null; });
    try {
      final auth = Supabase.instance.client.auth;
      if (usePhone) {
        await auth.signInWithOtp(phone: value, shouldCreateUser: createAccount);
      } else {
        await auth.signInWithOtp(email: value, shouldCreateUser: createAccount);
      }
      if (!mounted) return;
      setState(() {
        codeSent = true;
        notice = 'تم إرسال رمز التحقق. أدخل الرمز المكوّن من 6 أرقام.';
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر إرسال الرمز. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> verifyCode() async {
    final value = identifier.text.trim();
    final token = code.text.trim();
    if (!RegExp(r'^\\d{6}$').hasMatch(token)) {
      setState(() => error = 'أدخل رمز التحقق المكوّن من 6 أرقام.');
      return;
    }
    setState(() { loading = true; error = null; });
    try {
      if (usePhone) {
        await Supabase.instance.client.auth.verifyOTP(
          phone: value, token: token, type: OtpType.sms,
        );
      } else {
        await Supabase.instance.client.auth.verifyOTP(
          email: value, token: token, type: OtpType.email,
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'رمز التحقق غير صحيح أو انتهت صلاحيته.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    identifier.dispose();
    code.dispose();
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
                const Icon(Icons.graphic_eq_rounded, size: 76, color: Color(0xFFB78BFF)),
                const SizedBox(height: 12),
                const Text('غزالة', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
                const Text('مساحتك للصوت والتواصل', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 30),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('تسجيل الدخول'), icon: Icon(Icons.login)),
                    ButtonSegment(value: true, label: Text('إنشاء حساب'), icon: Icon(Icons.person_add_alt_1)),
                  ],
                  selected: {createAccount},
                  onSelectionChanged: loading || codeSent ? null : (v) => setState(() => createAccount = v.first),
                ),
                const SizedBox(height: 18),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('البريد الإلكتروني')),
                    ButtonSegment(value: true, label: Text('رقم الهاتف')),
                  ],
                  selected: {usePhone},
                  onSelectionChanged: loading || codeSent ? null : (v) => setState(() {
                    usePhone = v.first;
                    identifier.clear();
                    error = null;
                  }),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: identifier,
                  keyboardType: usePhone ? TextInputType.phone : TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: usePhone ? 'رقم الهاتف (+20...)' : 'البريد الإلكتروني',
                    border: const OutlineInputBorder(),
                  ),
                  enabled: !loading && !codeSent,
                ),
                if (codeSent) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: code,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'رمز التحقق',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                    enabled: !loading,
                  ),
                ],
                if (notice != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(notice!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB9E6C5))),
                ),
                if (error != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: loading ? null : (codeSent ? verifyCode : sendCode),
                    child: loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(codeSent ? 'تأكيد الرمز والدخول' : 'إرسال رمز التحقق'),
                  ),
                ),
                if (codeSent)
                  TextButton(
                    onPressed: loading ? null : () => setState(() {
                      codeSent = false;
                      code.clear();
                      notice = null;
                      error = null;
                    }),
                    child: const Text('تغيير البريد أو رقم الهاتف'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class WalletMenuPayload {
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final int vipLevel;
  final DateTime? vipExpiresAt;
  final List<Map<String, dynamic>> recentLedger;
  final Map<String, bool> shortcuts;

  const WalletMenuPayload({
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipLevel,
    required this.vipExpiresAt,
    required this.recentLedger,
    required this.shortcuts,
  });
}

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  WalletMenuPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadWallet();
  }

  Future<void> loadWallet() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض المحفظة.');
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(walletRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(vipRaw as Map);
      final ledgerRaw = await client.from('wallet_ledger')
        .select('kind,coin_delta,egp_delta,created_at,reference_type')
        .eq('user_id', user.id)
        .order('created_at', ascending: false).limit(10);
      final ledger = (ledgerRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      payload = WalletMenuPayload(
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipLevel: (vip['current_level'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
        recentLedger: ledger,
        shortcuts: const {
          'vip_center': true,
          'noble': false,
          'level': false,
          'group': false,
          'relationship': false,
          'store': false,
          'bag': true,
          'games': false,
          'ludo': false,
        },
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _amount(num value) => value.toString();

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadWallet,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('المحفظة والقائمة', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          if (loading) const Center(child: Padding(
            padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadWallet, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('رصيد الكوينز', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(p.coinBalance.toString(), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                const Divider(height: 24, color: Colors.white24),
                const Text('أرباح المضيف', style: TextStyle(color: Colors.white70)),
                Text('${_amount(p.hostEarningsEgp)} ج.م', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ]),
            ),
            Card(
              color: const Color(0xFF231D2D),
              margin: const EdgeInsets.only(top: 14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('مركز VIP', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('المستوى الحالي: ${p.vipLevel}'),
                  Text('رصيد VIP XP: ${p.vipXp}'),
                  Text('انتهاء الدورة: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّلة'}'),
                ]),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('القائمة المختصرة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ActionChip(
                avatar: const Icon(Icons.workspace_premium_outlined),
                label: const Text('VIP'),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم ربط بيانات VIP. تفاصيل الامتيازات ضمن مرحلة VIP النهائية.'))),
              ),
              ActionChip(
                avatar: const Icon(Icons.inventory_2_outlined),
                label: const Text('الحقيبة'),
                onPressed: () => Navigator.of(context).pop('bag'),
              ),
              const Chip(avatar: Icon(Icons.stars_outlined), label: Text('Noble - قيد التجهيز')),
              const Chip(avatar: Icon(Icons.sports_esports_outlined), label: Text('الألعاب غير مفعّلة')),
            ]),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('آخر حركات المحفظة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            if (p.recentLedger.isEmpty)
              const Text('لا توجد حركات مسجلة بعد.', style: TextStyle(color: Colors.white70)),
            ...p.recentLedger.map((entry) => Card(
              color: const Color(0xFF231D2D),
              child: ListTile(
                title: Text((entry['kind'] ?? 'حركة محفظة').toString()),
                subtitle: Text((entry['created_at'] ?? '').toString()),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${entry['coin_delta'] ?? 0} كوينز'),
                  Text('${entry['egp_delta'] ?? 0} ج.م', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
            )),
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'بوابة الشحن وتبادل العملات مؤجلان للمرحلة النهائية، والألعاب تظل مغلقة حتى اعتماد التراخيص.',
                style: TextStyle(color: Colors.white54, height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final pages = const [DiscoverScreen(), BagScreen(), AccountScreen()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('غزالة'),
        actions: [
          IconButton(
            tooltip: 'المحفظة والقائمة',
            onPressed: () async {
              final destination = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => const WalletScreen()),
              );
              if (destination == 'bag' && mounted) setState(() => selected = 1);
            },
            icon: const Icon(Icons.account_balance_wallet_outlined),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => Supabase.instance.client.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (value) => setState(() => selected = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'اكتشف'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'الحقيبة'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'حسابي'),
        ],
      ),
    );
  }
}

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> rooms = [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); loadRooms(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> loadRooms() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await Supabase.instance.client.from('rooms')
        .select('id,room_code,title,description,room_image_url,room_mode,max_seats,created_at')
        .eq('status', 'live').eq('visibility', 'public').eq('room_mode', 'voice')
        .order('created_at', ascending: false).limit(50);
      rooms = (result as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) { error = 'تعذر تحميل الغرف الصوتية حاليًا.'; }
    finally { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final term = search.text.trim().toLowerCase();
    final visible = rooms.where((r) =>
      term.isEmpty || '${r['title'] ?? ''} ${r['description'] ?? ''} ${r['room_code'] ?? ''}'.toLowerCase().contains(term)
    ).toList();
    return RefreshIndicator(
      onRefresh: loadRooms,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
            borderRadius: BorderRadius.circular(22)),
          child: const Row(children: [
            Icon(Icons.graphic_eq_rounded, size: 38, color: Color(0xFFE4C7FF)),
            SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('الغرف الصوتية', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text('اكتشف الغرف العامة المباشرة', style: TextStyle(color: Colors.white70)),
            ])),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(controller: search, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'ابحث باسم الغرفة أو رقمها',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.text.isEmpty ? null : IconButton(
              onPressed: () { search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
            filled: true, fillColor: const Color(0xFF231D2D),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
        const SizedBox(height: 12),
        Text('${visible.length} غرفة مباشرة', style: const TextStyle(color: Colors.white70)),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(36), child: CircularProgressIndicator())),
        if (!loading && error != null) Center(child: Column(children: [
          Text(error!, textAlign: TextAlign.center),
          TextButton(onPressed: loadRooms, child: const Text('إعادة المحاولة')),
        ])),
        if (!loading && error == null && visible.isEmpty)
          const Padding(padding: EdgeInsets.all(36), child: Text('لا توجد غرف صوتية عامة مباشرة الآن.', textAlign: TextAlign.center)),
        if (!loading && error == null) ...visible.map((r) => _RoomCard(
          room: r,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoomInfoScreen(room: r))),
        )),
      ]),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Map<String, dynamic> room;
  final VoidCallback onTap;
  const _RoomCard({required this.room, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    return Card(
      color: const Color(0xFF231D2D), margin: const EdgeInsets.only(bottom: 12), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Row(children: [
        SizedBox(width: 104, height: 112, child: url.isEmpty
          ? const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF)))
          : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) =>
              const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF))))),
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((room['title'] ?? 'غرفة صوتية').toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 5),
          Text((room['description'] ?? 'غرفة صوتية مباشرة').toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text('● مباشر • ${room['max_seats'] ?? 0} مقعد', style: const TextStyle(color: Color(0xFFD7B5FF), fontSize: 11)),
        ]))),
        const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.arrow_forward_ios, size: 13, color: Colors.white60)),
      ])),
    );
  }
}

class RoomInfoScreen extends StatelessWidget {
  final Map<String, dynamic> room;
  const RoomInfoScreen({super.key, required this.room});

  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    final roomId = room['id']?.toString() ?? '';
    final maxSeats = (room['max_seats'] as num?)?.toInt() ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('الغرفة الصوتية')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 210,
              child: url.isEmpty
                  ? const ColoredBox(
                      color: Color(0xFF352A42),
                      child: Icon(Icons.graphic_eq, size: 70),
                    )
                  : Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                        color: Color(0xFF352A42),
                        child: Icon(Icons.graphic_eq, size: 70),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            (room['title'] ?? 'غرفة صوتية').toString(),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            (room['description'] ?? 'لا يوجد وصف للغرفة.').toString(),
            style: const TextStyle(color: Colors.white70, height: 1.6),
          ),
          ListTile(
            leading: const Icon(Icons.confirmation_number_outlined),
            title: const Text('رقم الغرفة'),
            subtitle: Text((room['room_code'] ?? '—').toString()),
          ),
          ListTile(
            leading: const Icon(Icons.event_seat_outlined),
            title: const Text('سعة المقاعد'),
            subtitle: Text('$maxSeats مقعد'),
          ),
          const SizedBox(height: 8),
          const Text(
            'المقاعد والحضور',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (roomId.isNotEmpty)
            RoomSeatBoard(roomId: roomId, seatCapacity: maxSeats)
          else
            const Text('معرّف الغرفة غير متاح لعرض المقاعد.'),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'تحديث المقاعد مباشر من قاعدة البيانات. الانضمام الصوتي وأدوات الغرفة ستُربط بمسارات الصلاحيات المعتمدة قبل تفعيلها.',
              style: TextStyle(color: Colors.white60, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class RoomSeatBoard extends StatefulWidget {
  final String roomId;
  final int seatCapacity;

  const RoomSeatBoard({
    super.key,
    required this.roomId,
    required this.seatCapacity,
  });

  @override
  State<RoomSeatBoard> createState() => _RoomSeatBoardState();
}

class _RoomSeatBoardState extends State<RoomSeatBoard> {
  late final Stream<List<Map<String, dynamic>>> _seatStream;

  @override
  void initState() {
    super.initState();
    _seatStream = Supabase.instance.client
        .from('room_seats')
        .stream(primaryKey: ['room_id', 'seat_no'])
        .eq('room_id', widget.roomId);
  }

  Future<Map<String, Map<String, dynamic>>> _loadSeatProfiles(
    List<Map<String, dynamic>> seats,
  ) async {
    final ids = seats
        .map((seat) => seat['user_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return {};
    final rows = await Supabase.instance.client
        .from('profiles')
        .select('id,display_name,avatar_url,vip_level')
        .inFilter('id', ids);
    return {
      for (final row in rows)
        (row['id'] ?? '').toString(): Map<String, dynamic>.from(row as Map),
    };
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _seatStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'تعذر تحميل المقاعد حاليًا.',
            style: TextStyle(color: Colors.white70),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final seats = snapshot.data!;
        final profilesFuture = _loadSeatProfiles(seats);
        return FutureBuilder<Map<String, Map<String, dynamic>>>(
          future: profilesFuture,
          builder: (context, profilesSnapshot) {
            if (profilesSnapshot.hasError) {
              return const Text(
                'تعذر تحميل بيانات أصحاب المقاعد.',
                style: TextStyle(color: Colors.white70),
              );
            }
            if (!profilesSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final profiles = profilesSnapshot.data!;
            final byNumber = <int, Map<String, dynamic>>{
              for (final seat in seats)
                (seat['seat_no'] as num).toInt(): seat,
            };
            final count = widget.seatCapacity.clamp(0, 30);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${seats.where((seat) => seat['user_id'] != null).length} / $count مشغول',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: count,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                    childAspectRatio: 0.92,
                  ),
                  itemBuilder: (context, index) {
                    final seat = byNumber[index + 1];
                    final userId = seat?['user_id']?.toString();
                    final profile = userId == null ? null : profiles[userId];
                    final name = profile?['display_name']?.toString() ?? 'مقعد فارغ';
                    final avatar = profile?['avatar_url']?.toString() ?? '';
                    final vip = (profile?['vip_level'] as num?)?.toInt() ?? 0;
                    final occupied = userId != null;
                    final muted = seat?['is_muted'] == true;
                    final locked = seat?['is_locked'] == true;
                    return Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF231D2D),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: occupied
                              ? const Color(0xFFB78BFF)
                              : Colors.white12,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundImage: avatar.isEmpty
                                ? null
                                : NetworkImage(avatar),
                            child: avatar.isEmpty
                                ? Icon(
                                    locked
                                        ? Icons.lock_outline
                                        : Icons.person_outline,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10),
                          ),
                          if (vip > 0)
                            Text(
                              'VIP $vip',
                              style: const TextStyle(
                                fontSize: 9,
                                color: Color(0xFFE4C7FF),
                              ),
                            ),
                          if (occupied && muted)
                            const Icon(Icons.mic_off, size: 13),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
}


class GiftBannerOverlay extends StatelessWidget {
  final String senderName;
  final String receiverName;
  final String giftText;
  final String vipLabel;
  final String avatarUrl;
  final String giftUrl;

  const GiftBannerOverlay({
    super.key,
    required this.senderName,
    required this.receiverName,
    required this.giftText,
    required this.vipLabel,
    required this.avatarUrl,
    required this.giftUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFFEC4899), Color(0xFFF59E0B)],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFF352A42),
          backgroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
          child: avatarUrl.isEmpty ? const Icon(Icons.person, size: 18) : null,
        ),
        const SizedBox(width: 8),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${vipLabel.isEmpty ? '' : '$vipLabel  '}$senderName  ←  $receiverName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            ),
            Text(giftText, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFFEF08A), fontSize: 11)),
          ],
        )),
        const SizedBox(width: 8),
        if (giftUrl.isEmpty)
          const Icon(Icons.card_giftcard, size: 34, color: Color(0xFFFEF08A))
        else
          Image.network(giftUrl, width: 34, height: 34, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, size: 30, color: Color(0xFFFEF08A))),
      ]),
    );
  }
}

class RoomToolsBottomSheet extends StatelessWidget {
  final void Function(String action) onAction;

  const RoomToolsBottomSheet({super.key, required this.onAction});

  static Future<void> show(
    BuildContext context, {
    required void Function(String action) onAction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoomToolsBottomSheet(onAction: onAction),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF1F1633),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(child: Container(
              width: 42, height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
            )),
            _sectionTitle('الترفيهية'),
            _grid([
              ('red_envelope', 'ظرف أحمر', Icons.card_giftcard, false),
              ('salute', 'تحية', Icons.celebration, false),
              ('pk', 'PK', Icons.sports_kabaddi, false),
              ('counter', 'عداد', Icons.shield, false),
              ('lottery', 'Lottery', Icons.grid_view, false),
              ('game_center', 'مركز الألعاب', Icons.sports_esports, false),
            ]),
            _sectionTitle('أدوات الإدارة'),
            _grid([
              ('sound_effect', 'مؤثر صوتي', Icons.graphic_eq, false),
              ('music', 'موسيقى', Icons.music_note, false),
              ('room_settings', 'إعدادات', Icons.tune, false),
              ('clear_chat', 'مسح الكتابة', Icons.cleaning_services, false),
              ('kick_logs', 'سجل الطرد', Icons.person_off, false),
              ('room_bg', 'خلفية', Icons.wallpaper, false),
              ('seat_count', 'عدد المقاعد', Icons.event_seat, true),
              ('lock_room', 'قفل الغرفة', Icons.lock, false),
            ]),
            _sectionTitle('أدوات أخرى'),
            _grid([
              ('mic_toggle', 'المايك', Icons.volume_up, false),
              ('share_room', 'مشاركة', Icons.share, false),
              ('visual_effect', 'مؤثر بصري', Icons.auto_awesome, false),
              ('more_tools', 'المزيد', Icons.more_horiz, false),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 10),
    child: Text(text, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
  );

  Widget _grid(List<(String, String, IconData, bool)> items) => Wrap(
    spacing: 14,
    runSpacing: 14,
    children: items.map((item) {
      final (action, label, icon, isNew) = item;
      return SizedBox(
        width: 72,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).pop();
            onAction(action);
          },
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(color: const Color(0xFF2E224A), borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white),
              ),
              if (isNew) Positioned(
                top: -6, right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFE11D48), borderRadius: BorderRadius.circular(10)),
                  child: const Text('جديد', style: TextStyle(color: Colors.white, fontSize: 10)),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11)),
          ]),
        ),
      );
    }).toList(),
  );
}

class RoomMicControlBar extends StatelessWidget {
  final bool isMuted;
  final bool isSeatLocked;
  final VoidCallback onLockSeat;
  final VoidCallback onMuteToggle;
  final VoidCallback onInvite;
  final VoidCallback onLeaveSeat;

  const RoomMicControlBar({
    super.key,
    required this.isMuted,
    required this.isSeatLocked,
    required this.onLockSeat,
    required this.onMuteToggle,
    required this.onInvite,
    required this.onLeaveSeat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: const BoxDecoration(
        color: Color(0xFF241A3B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _button(isSeatLocked ? 'فتح المقعد' : 'قفل المقعد',
            isSeatLocked ? Icons.lock_open : Icons.lock, onLockSeat),
          _button(isMuted ? 'إلغاء الميوت' : 'ميوت',
            isMuted ? Icons.mic : Icons.mic_off, onMuteToggle),
          _button('دعوة', Icons.mail_outline, onInvite),
          _button('مغادرة المقعد', Icons.chair_alt, onLeaveSeat),
        ],
      ),
    );
  }

  Widget _button(String label, IconData icon, VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(color: const Color(0xFF362857), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ]),
    ),
  );
}

class ProfileCosmeticsPayload {
  final String userId;
  final String displayName;
  final String userCodeId;
  final String? country;
  final int followersCount;
  final String bio;
  final String? gender;
  final int? age;
  final int vipLevel;
  final int? nobleLevel;
  final bool isHost;
  final String? frameUrl;
  final String? profileBgUrl;
  final String? activeTitleLabel;
  final List<String> badgesShowcase;
  final List<Map<String, dynamic>> giftWall;
  final String? relationship;
  final String? avatarUrl;
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final DateTime? vipExpiresAt;

  const ProfileCosmeticsPayload({
    required this.userId,
    required this.displayName,
    required this.userCodeId,
    required this.country,
    required this.followersCount,
    required this.bio,
    required this.gender,
    required this.age,
    required this.vipLevel,
    required this.nobleLevel,
    required this.isHost,
    required this.frameUrl,
    required this.profileBgUrl,
    required this.activeTitleLabel,
    required this.badgesShowcase,
    required this.giftWall,
    required this.relationship,
    required this.avatarUrl,
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipExpiresAt,
  });
}

class ProfileHeaderCard extends StatelessWidget {
  final String name;
  final String idText;
  final String country;
  final int followers;
  final String bio;
  final String? avatarUrl;
  final String? frameUrl;
  final int vipLevel;
  final String? titleLabel;
  final List<String> badges;

  const ProfileHeaderCard({
    super.key,
    required this.name,
    required this.idText,
    required this.country,
    required this.followers,
    required this.bio,
    required this.avatarUrl,
    required this.frameUrl,
    required this.vipLevel,
    required this.titleLabel,
    required this.badges,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF49315F), Color(0xFF231D2D)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Stack(alignment: Alignment.center, children: [
          CircleAvatar(
            radius: 42,
            backgroundImage: avatarUrl == null || avatarUrl!.isEmpty
                ? null : NetworkImage(avatarUrl!),
            child: avatarUrl == null || avatarUrl!.isEmpty
                ? const Icon(Icons.person, size: 42) : null,
          ),
          if (frameUrl != null && frameUrl!.isNotEmpty)
            SizedBox(
              width: 104,
              height: 104,
              child: Image.network(frameUrl!, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
        ]),
        const SizedBox(height: 12),
        Text(name, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text('ID: $idText', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 5),
        Text('$country  •  $followers متابع',
          style: const TextStyle(color: Colors.white70, fontSize: 12)),
        if (vipLevel > 0) ...[
          const SizedBox(height: 8),
          Chip(
            avatar: const Icon(Icons.workspace_premium, size: 17),
            label: Text('VIP $vipLevel'),
          ),
        ],
        if (badges.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 5,
            children: badges.map((badge) => Chip(label: Text(badge))).toList(),
          ),
        ],
        if ((titleLabel ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(titleLabel!,
              style: const TextStyle(color: Color(0xFFE4C7FF))),
          ),
        if (bio.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(bio, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.6)),
          ),
      ]),
    );
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  ProfileCosmeticsPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض حسابك.');
      final profileRaw = await client.from('profiles')
        .select('id,display_name,account_code,country_code,bio,avatar_url,role,exp,level,is_verified')
        .eq('id', user.id).single();
      final profile = Map<String, dynamic>.from(profileRaw as Map);
      final summaryRaw = await client.rpc('ghazala_public_profile_summary',
        params: {'p_target_user_id': user.id});
      final summary = Map<String, dynamic>.from(summaryRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(vipRaw as Map);
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(walletRaw as Map);
      final equippedRaw = await client.rpc('ghazala_get_my_equipped_cosmetics');
      final equipped = (equippedRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final frameRows = equipped.where((e) => e['item_type'] == 'frame').toList();
      final frame = frameRows.isEmpty ? null : frameRows.first;
      final giftsRaw = await client.from('gift_events')
        .select('gift_id,quantity,total_coins,created_at')
        .eq('recipient_id', user.id)
        .order('created_at', ascending: false).limit(6);
      final gifts = (giftsRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final level = (summary['vip_level'] ?? vip['current_level'] ?? 0) as num;
      final badges = <String>[
        if (level > 0) 'VIP ${level.toInt()}',
        if (profile['is_verified'] == true) 'موثّق',
        if (summary['is_host'] == true) 'HOST',
      ];
      final titleCode = summary['vip_title_code']?.toString();
      final achievementRows = (summary['achievements'] as List? ?? [])
        .whereType<Map>().where((e) => e['title_ar'] != null).toList();
      final achievement = achievementRows.isEmpty
        ? null : Map<String, dynamic>.from(achievementRows.first);
      payload = ProfileCosmeticsPayload(
        userId: user.id,
        displayName: (profile['display_name'] ?? 'عضو غزالة').toString(),
        userCodeId: (profile['account_code'] ?? user.id.substring(0, 8)).toString(),
        country: profile['country_code']?.toString(),
        followersCount: (summary['followers_count'] as num?)?.toInt() ?? 0,
        bio: (profile['bio'] ?? '').toString(),
        gender: null,
        age: null,
        vipLevel: level.toInt(),
        nobleLevel: null,
        isHost: summary['is_host'] == true,
        frameUrl: frame?['asset_url']?.toString(),
        profileBgUrl: null,
        activeTitleLabel: titleCode == null ? achievement?['title_ar']?.toString() : 'لقب VIP ${level.toInt()}',
        badgesShowcase: badges,
        giftWall: gifts,
        relationship: null,
        avatarUrl: profile['avatar_url']?.toString(),
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadProfile,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (loading) const Padding(
            padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadProfile, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
            ProfileHeaderCard(
              name: p.displayName,
              idText: p.userCodeId,
              country: p.country ?? 'الدولة غير محددة',
              followers: p.followersCount,
              bio: p.bio,
              avatarUrl: p.avatarUrl,
              frameUrl: p.frameUrl,
              vipLevel: p.vipLevel,
              titleLabel: p.activeTitleLabel,
              badges: p.badgesShowcase,
            ),
            const SizedBox(height: 12),
            _AccountInfoCard(title: 'إحصائيات الحساب', rows: [
              'المتابعون: ${p.followersCount}',
              'الدولة: ${p.country ?? 'غير محددة'}',
              'مستوى VIP: ${p.vipLevel}',
              'رصيد VIP XP: ${p.vipXp}',
              'موعد انتهاء VIP: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّل'}',
            ]),
            _AccountInfoCard(title: 'المحفظة', rows: [
              'الكوينز: ${p.coinBalance}',
              'أرباح المضيف: ${p.hostEarningsEgp.toString()} ج.م',
            ]),
            _AccountInfoCard(title: 'حائط الهدايا', rows: p.giftWall.isEmpty
              ? ['لا توجد هدايا مستلمة بعد.']
              : p.giftWall.map((g) => 'هدية × ${g['quantity']} · ${g['total_coins']} كوينز').toList()),
          ],
        ],
      ),
    );
  }
}

class _AccountInfoCard extends StatelessWidget {
  final String title;
  final List<String> rows;
  const _AccountInfoCard({required this.title, required this.rows});
  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFF231D2D),
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...rows.map((row) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(row, style: const TextStyle(color: Colors.white70)),
        )),
      ]),
    ),
  );
}

class BagScreen extends StatefulWidget {
  const BagScreen({super.key});
  @override
  State<BagScreen> createState() => _BagScreenState();
}

class _BagScreenState extends State<BagScreen> {
  static const categories = <String, String>{
    'all': 'الكل',
    'frame': 'الإطارات',
    'bubble': 'فقاعات الدردشة',
    'entrance': 'الدخول والمركبات',
    'room_bg': 'خلفيات الغرف',
    'profile_bg': 'خلفيات الملف',
    'throne': 'العروش',
  };
  String category = 'all';
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadBag();
  }

  Future<void> loadBag() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await Supabase.instance.client.rpc('ghazala_get_my_inventory_v3');
      items = (result as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      error = 'تعذر تحميل الحقيبة. تحقق من تفعيل خدمة الحقيبة في قاعدة البيانات.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  bool matches(Map<String, dynamic> item) {
    if (category == 'all') return true;
    final type = item['item_type']?.toString() ?? '';
    if (category == 'entrance') return ['entrance', 'entrance_effect', 'vehicle'].contains(type);
    return type == category;
  }

  Future<void> equip(Map<String, dynamic> item) async {
    final id = item['inventory_id']?.toString();
    if (id == null) return;
    try {
      await Supabase.instance.client.rpc('ghazala_equip_inventory_item', params: {'p_inventory_id': id});
      await loadBag();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لم نتمكن من تفعيل العنصر.')),
      );
    }
  }

  Future<void> unequip(Map<String, dynamic> item) async {
    try {
      await Supabase.instance.client.rpc('ghazala_unequip_cosmetic',
        params: {'p_item_type': item['item_type']});
      await loadBag();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لم نتمكن من إزالة التفعيل.')),
      );
    }
  }

  String itemName(Map<String, dynamic> item) =>
      (item['name_ar'] ?? item['item_code'] ?? 'عنصر').toString();

  @override
  Widget build(BuildContext context) {
    final visible = items.where(matches).toList();
    final activeCount = items.where((e) => e['status'] == 'active').length;
    return RefreshIndicator(
      onRefresh: loadBag,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(children: [
              const Icon(Icons.inventory_2_rounded, size: 34, color: Color(0xFFE4C7FF)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('حقيبتي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text('$activeCount عنصر ساري', style: const TextStyle(color: Colors.white70)),
              ])),
            ]),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: categories.entries.map((entry) {
            final selected = category == entry.key;
            return ChoiceChip(label: Text(entry.value), selected: selected,
              onSelected: (_) => setState(() => category = entry.key));
          }).toList()),
          const SizedBox(height: 16),
          if (loading) const Center(child: Padding(
            padding: EdgeInsets.all(36), child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadBag, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && error == null && visible.isEmpty)
            const Padding(padding: EdgeInsets.all(36),
              child: Text('لا توجد عناصر في هذا القسم بعد.', textAlign: TextAlign.center)),