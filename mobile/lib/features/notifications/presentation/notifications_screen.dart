import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    if (mounted) setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw StateError('authentication_required');
      final rows = await client
          .from('notifications')
          .select('id,kind,title_ar,body_ar,read_at,created_at,payload')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(100);
      items = (rows as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (_) {
      error = 'تعذر تحميل الإشعارات حاليًا.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> markRead(Map<String, dynamic> item) async {
    if (item['read_at'] != null) return;
    try {
      await Supabase.instance.client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', item['id'].toString());
      if (!mounted) return;
      setState(() {
        item['read_at'] = DateTime.now().toUtc().toIso8601String();
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تحديث حالة الإشعار.')),
      );
    }
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    return date.toLocal().toString().split('.').first;
  }

  @override
  Widget build(BuildContext context) {
    final unread = items.where((item) => item['read_at'] == null).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(unread == 0 ? 'الإشعارات' : 'الإشعارات ($unread)'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: loading ? null : loadNotifications,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadNotifications,
        child: loading
            ? const ListView(
                children: [
                  SizedBox(height: 180),
                  Center(child: CircularProgressIndicator()),
                ],
              )
            : error != null
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      Text(error!, textAlign: TextAlign.center),
                      TextButton(
                        onPressed: loadNotifications,
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  )
                : items.isEmpty
                    ? const ListView(
                        children: [
                          SizedBox(height: 160),
                          Icon(Icons.notifications_none, size: 54, color: Colors.white54),
                          SizedBox(height: 12),
                          Center(child: Text('لا توجد إشعارات حتى الآن.')),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final isUnread = item['read_at'] == null;
                          final body = item['body_ar']?.toString() ?? '';
                          return Card(
                            color: isUnread
                                ? const Color(0xFF352A42)
                                : const Color(0xFF231D2D),
                            child: ListTile(
                              onTap: () => markRead(item),
                              leading: Icon(
                                isUnread
                                    ? Icons.notifications_active_outlined
                                    : Icons.notifications_none,
                                color: const Color(0xFFD7B5FF),
                              ),
                              title: Text(
                                item['title_ar']?.toString() ?? 'إشعار من غزالة',
                                style: TextStyle(
                                  fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (body.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(body),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    _dateLabel(item['created_at']),
                                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                                  ),
                                ],
                              ),
                              trailing: isUnread
                                  ? const Icon(Icons.circle, size: 9, color: Color(0xFFD7B5FF))
                                  : null,
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
