import 'package:supabase_flutter/supabase_flutter.dart';

/// Read-only data access for public voice-room discovery and room occupancy.
/// Authorization remains enforced by the signed-in Supabase client and RLS.
class RoomRepository {
  final SupabaseClient _client;

  RoomRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<Map<String, dynamic>>> fetchPublicVoiceRooms() async {
    final result = await _client
        .from('rooms')
        .select(
          'id,room_code,title,description,room_image_url,room_mode,max_seats,created_at',
        )
        .eq('status', 'live')
        .eq('visibility', 'public')
        .eq('room_mode', 'voice')
        .order('created_at', ascending: false)
        .limit(50);
    return (result as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Stream<List<Map<String, dynamic>>> watchRoomSeats(String roomId) {
    return _client
        .from('room_seats')
        .stream(primaryKey: const ['room_id', 'seat_no'])
        .eq('room_id', roomId);
  }

  Future<Map<String, Map<String, dynamic>>> fetchSeatProfiles(
    List<Map<String, dynamic>> seats,
  ) async {
    final ids = seats
        .map((seat) => seat['user_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return {};

    final rows = await _client
        .from('profiles')
        .select('id,display_name,avatar_url,vip_level')
        .inFilter('id', ids);

    return {
      for (final row in rows)
        (row['id'] ?? '').toString(): Map<String, dynamic>.from(row as Map),
    };
  }
}
