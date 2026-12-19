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
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  String? error;

  Future<void> signIn() async {
    setState(() { loading = true; error = null; });
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: email.text.trim(),
        password: password.text,
      );
    } on AuthException catch (e) {
      setState(() => error = e.message);
    } catch (_) {
      setState(() => error = 'تعذر تسجيل الدخول. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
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
                const SizedBox(height: 36),
                TextField(controller: email, keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'البريد الإلكتروني', border: OutlineInputBorder())),
                const SizedBox(height: 14),
                TextField(controller: password, obscureText: true,
                  decoration: const InputDecoration(labelText: 'كلمة المرور', border: OutlineInputBorder())),
                if (error != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(error!, style: const TextStyle(color: Colors.redAccent)),
                ),
                const SizedBox(height: 20),
                SizedBox(width: double.infinity, child: FilledButton(
                  onPressed: loading ? null : signIn,
                  child: loading ? const CircularProgressIndicator() : const Text('تسجيل الدخول'),
                )),
              ],
            ),
          ),
        ),
      ),
    ),
  );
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
    final pages = const [DiscoverPlaceholder(), BagScreen(), AccountScreen()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('غزالة'),
        actions: [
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
    return Scaffold(appBar: AppBar(title: const Text('تفاصيل الغرفة')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(height: 210,
          child: url.isEmpty ? const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 70))
            : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) =>
                const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 70))))),
        const SizedBox(height: 18),
        Text((room['title'] ?? 'غرفة صوتية').toString(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text((room['description'] ?? 'لا يوجد وصف للغرفة.').toString(), style: const TextStyle(color: Colors.white70, height: 1.6)),
        ListTile(leading: const Icon(Icons.confirmation_number_outlined), title: const Text('رقم الغرفة'), subtitle: Text((room['room_code'] ?? '—').toString())),
        ListTile(leading: const Icon(Icons.event_seat_outlined), title: const Text('سعة المقاعد'), subtitle: Text('${room['max_seats'] ?? 0} مقعد')),
        const Padding(padding: EdgeInsets.all(12), child: Text(
          'صفحة تفاصيل الغرفة جاهزة. ربط الانضمام الصوتي المباشر سيأتي بعد استكمال مسار الدخول والصلاحيات.',
          style: TextStyle(color: Colors.white60, height: 1.6))),
      ]));
  }
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    return Center(child: Text('حساب غزالة\n${user?.email ?? ''}',
      textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, height: 1.8)));
  }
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
          if (!loading && error == null) ...visible.map((item) {
            final equipped = item['is_equipped'] == true;
            final expiry = DateTime.tryParse(item['expires_at']?.toString() ?? '');
            final source = item['source'] == 'vip' ? 'مكافأة VIP' : 'المتجر';
            final canEquip = ['frame', 'entrance_effect'].contains(item['item_type']);
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF231D2D),
                borderRadius: BorderRadius.circular(18), border: Border.all(color: equipped ? const Color(0xFFB78BFF) : Colors.white12)),
              child: Row(children: [
                Container(width: 62, height: 62,
                  decoration: BoxDecoration(color: const Color(0xFF352A42), borderRadius: BorderRadius.circular(14)),
                  child: (item['asset_url']?.toString().isNotEmpty ?? false) ? Image.network(item['asset_url'].toString(), fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.auto_awesome, color: Color(0xFFE4C7FF), size: 30)) : const Icon(Icons.auto_awesome, color: Color(0xFFE4C7FF), size: 30)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(itemName(item), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(source, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  if (expiry != null) Text('ينتهي: ${expiry.toLocal()}',
                    style: const TextStyle(color: Colors.white60, fontSize: 11)),
                  if (equipped) const Text('مفعّل الآن', style: TextStyle(color: Color(0xFFD7B5FF), fontSize: 12)),
                ])),
                if (equipped) IconButton(
                  tooltip: 'إزالة التفعيل',
                  onPressed: () => unequip(item),
                  icon: const Icon(Icons.remove_circle_outline, color: Color(0xFFE53955)),
                ) else if (canEquip && item['status'] == 'active')
                  IconButton(
                    tooltip: 'تفعيل',
                    onPressed: () => equip(item),
                    icon: const Icon(Icons.check_circle_outline, color: Color(0xFFB78BFF)),
                  ),
              ]),
            );
          }),
        ],
      ),
    );
  }
}
