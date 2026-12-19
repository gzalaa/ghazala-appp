import 'package:supabase_flutter/supabase_flutter.dart';

/// Data access and RPC wrappers for discovery, occupancy, chat, and room tools.
/// Mutations use server RPCs; authorization remains enforced by Supabase.
class RoomRepository {
  final SupabaseClient _client;

  RoomRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  String? get currentUserId => _client.auth.currentUser?.id;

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

  /// Claims an available public room seat. The database enforces account,
  /// room visibility, block, occupancy, and lock checks.
  Future<int> claimRoomSeat(String roomId, int seatNo) async {
    final result = await _client.rpc(
      'ghazala_claim_room_seat',
      params: {'p_room_id': roomId, 'p_seat_no': seatNo},
    );
    return (result as num).toInt();
  }

  /// Claims a seat in a password-protected room; password validation stays
  /// inside the SECURITY DEFINER database function.
  Future<int> claimRoomSeatWithPassword(
    String roomId,
    int seatNo,
    String? password,
  ) async {
    final result = await _client.rpc(
      'ghazala_claim_room_seat_with_password',
      params: {
        'p_room_id': roomId,
        'p_seat_no': seatNo,
        'p_password': password,
      },
    );
    return (result as num).toInt();
  }

  Future<bool> leaveRoomSeat(String roomId) async {
    final result = await _client.rpc(
      'ghazala_leave_room_seat',
      params: {'p_room_id': roomId},
    );
    return result == true;
  }

  Future<bool> setMyRoomMicState(String roomId, {required bool muted}) async {
    final result = await _client.rpc(
      'ghazala_set_my_room_mic_state',
      params: {'p_room_id': roomId, 'p_muted': muted},
    );
    return result == true;
  }

  /// This RPC is owner-only. Moderators cannot use it to lock another seat.
  Future<bool> setRoomSeatControls(
    String roomId,
    int seatNo, {
    required bool muted,
    required bool locked,
  }) async {
    final result = await _client.rpc(
      'ghazala_set_room_seat_controls',
      params: {
        'p_room_id': roomId,
        'p_seat_no': seatNo,
        'p_is_muted': muted,
        'p_is_locked': locked,
      },
    );
    return result == true;
  }

  /// Streams messages visible to the signed-in room participants. The table's
  /// RLS policy remains the authority for room membership and suspended users.
  Stream<List<Map<String, dynamic>>> watchRoomMessages(String roomId) {
    return _client
        .from('room_messages')
        .stream(primaryKey: const ['id'])
        .eq('room_id', roomId);
  }

  /// Returns only the caller's own moderator permissions plus room ownership.
  /// The database RPCs remain the final authorization boundary.
  Future<Map<String, dynamic>> fetchRoomManagementContext(String roomId) async {
    final userId = currentUserId;
    if (userId == null) throw StateError('authentication_required');
    final room = await _client
        .from('rooms')
        .select('owner_id,max_seats')
        .eq('id', roomId)
        .maybeSingle();
    if (room == null) throw StateError('room_not_found');
    final isOwner = room['owner_id']?.toString() == userId;
    final profile = await _client
        .from('profiles')
        .select('role')
        .eq('id', userId)
        .maybeSingle();
    final isSuperAdmin = profile?['role']?.toString() == 'super_admin';
    final moderator = isOwner
        ? <String, dynamic>{}
        : await _client
            .from('room_moderators')
            .select('can_kick_users,can_lock_room,can_clear_chat')
            .eq('room_id', roomId)
            .eq('user_id', userId)
            .maybeSingle();
    return {
      'is_owner': isOwner,
      'is_super_admin': isSuperAdmin,
      'max_seats': (room['max_seats'] as num?)?.toInt() ?? 0,
      'can_kick_users': isOwner || moderator?['can_kick_users'] == true,
      'can_lock_room': isOwner || moderator?['can_lock_room'] == true,
      'can_clear_chat': isOwner || moderator?['can_clear_chat'] == true,
    };
  }

  Future<List<Map<String, dynamic>>> fetchRoomSeatStates(
    String roomId,
  ) async {
    final rows = await _client
        .from('room_seats')
        .select('seat_no,user_id,is_muted,is_locked')
        .eq('room_id', roomId)
        .order('seat_no');
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> fetchOccupiedRoomSeats(
    String roomId,
  ) async {
    final rows = await _client
        .from('room_seats')
        .select('seat_no,user_id,is_muted,is_locked')
        .eq('room_id', roomId)
        .not('user_id', 'is', null)
        .order('seat_no');
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }


  Future<List<Map<String, dynamic>>> fetchActiveGifts() async {
    final rows = await _client
        .from('gifts')
        .select('id,code,name_ar,name_en,coin_price,animation_key')
        .eq('is_active', true)
        .order('coin_price');
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }


  Future<List<Map<String, dynamic>>> fetchRoomGiftRecipients(
    String roomId,
  ) async {
    final room = await _client
        .from('rooms')
        .select('owner_id')
        .eq('id', roomId)
        .maybeSingle();
    if (room == null) throw StateError('room_not_found');
    final seats = await fetchOccupiedRoomSeats(roomId);
    final ids = <String>{
      if (room['owner_id'] != null) room['owner_id'].toString(),
      ...seats
          .map((seat) => seat['user_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty),
    };
    ids.remove(currentUserId);
    if (ids.isEmpty) return [];
    final rows = await _client
        .from('profiles')
        .select('id,display_name,avatar_url')
        .inFilter('id', ids.toList());
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<String> sendRoomGift({
    required String roomId,
    required String recipientId,
    required String giftId,
    required int quantity,
    required String idempotencyKey,
  }) async {
    final result = await _client.rpc(
      'ghazala_send_gift',
      params: {
        'p_room_id': roomId,
        'p_recipient_id': recipientId,
        'p_gift_id': giftId,
        'p_quantity': quantity,
        'p_idempotency_key': idempotencyKey,
      },
    );
    return result.toString();
  }

  /// Realtime room gift events are read through the existing room-audience RLS.
  Stream<List<Map<String, dynamic>>> watchRoomGiftEvents(String roomId) {
    return _client
        .from('gift_events')
        .stream(primaryKey: const ['id'])
        .eq('room_id', roomId);
  }

  Future<List<Map<String, dynamic>>> fetchRoomGiftEventDetails(
    List<Map<String, dynamic>> events,
  ) async {
    if (events.isEmpty) return [];
    final userIds = events
        .expand((event) => [
              event['sender_id']?.toString() ?? '',
              event['recipient_id']?.toString() ?? '',
            ])
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final giftIds = events
        .map((event) => event['gift_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    final profileRows = userIds.isEmpty
        ? <dynamic>[]
        : await _client
            .from('profiles')
            .select('id,display_name,avatar_url')
            .inFilter('id', userIds);
    final giftRows = giftIds.isEmpty
        ? <dynamic>[]
        : await _client
            .from('gifts')
            .select('id,name_ar,name_en,animation_key')
            .inFilter('id', giftIds);

    final profiles = {
      for (final row in profileRows)
        row['id'].toString(): Map<String, dynamic>.from(row as Map),
    };
    final gifts = {
      for (final row in giftRows)
        row['id'].toString(): Map<String, dynamic>.from(row as Map),
    };

    final sorted = [...events]
      ..sort((a, b) => DateTime.parse(
            b['created_at'].toString(),
          ).compareTo(DateTime.parse(a['created_at'].toString())));
    return sorted.take(30).map((event) {
      final senderId = event['sender_id'].toString();
      final recipientId = event['recipient_id'].toString();
      final giftId = event['gift_id'].toString();
      return {
        ...event,
        'sender': profiles[senderId] ?? const {},
        'recipient': profiles[recipientId] ?? const {},
        'gift': gifts[giftId] ?? const {},
      };
    }).toList();
  }


  Future<List<Map<String, dynamic>>> fetchRoomPkCandidates(String roomId) async {
    final seats = await fetchOccupiedRoomSeats(roomId);
    final eligible = seats.where((seat) =>
      seat['user_id'] != null &&
      seat['user_id'].toString() != currentUserId &&
      seat['is_locked'] != true
    ).toList();
    final profiles = await fetchSeatProfiles(eligible);
    return eligible.map((seat) {
      final id = seat['user_id'].toString();
      return {
        'user_id': id,
        'display_name': profiles[id]?['display_name'] ?? 'عضو',
        'seat_no': seat['seat_no'],
      };
    }).toList();
  }

  Stream<List<Map<String, dynamic>>> watchRoomPkBattles(String roomId) {
    return _client.from('pk_battles')
      .stream(primaryKey: const ['id']).eq('room_id', roomId);
  }

  Future<String> createPkBattle({required String roomId, required String hostB}) async {
    final result = await _client.rpc('ghazala_create_pk_battle', params: {
      'p_room_id': roomId, 'p_host_b': hostB, 'p_duration_minutes': 5,
    });
    return result.toString();
  }

  Future<String?> finalizePkBattle(String battleId) async {
    final result = await _client.rpc('ghazala_finalize_pk_battle',
      params: {'p_battle_id': battleId});
    return result?.toString();
  }

  Future<String> sendRoomMessage(String roomId, String body) async {
    final result = await _client.rpc(
      'ghazala_send_room_message',
      params: {'p_room_id': roomId, 'p_body': body},
    );
    return result.toString();
  }

  Future<int> clearRoomChat(String roomId) async {
    final result = await _client.rpc(
      'ghazala_clear_room_chat',
      params: {'p_room_id': roomId},
    );
    return (result as num).toInt();
  }

  Future<bool> kickRoomMember(String roomId, String targetUserId) async {
    final result = await _client.rpc(
      'ghazala_room_moderator_kick',
      params: {
        'p_room_id': roomId,
        'p_target_user_id': targetUserId,
      },
    );
    return result == true;
  }

  Future<bool> setRoomPassword(String roomId, String? password) async {
    final result = await _client.rpc(
      'ghazala_set_room_password',
      params: {'p_room_id': roomId, 'p_password': password},
    );
    return result == true;
  }

  Future<int> setRoomSeatCapacity(String roomId, int maxSeats) async {
    final result = await _client.rpc(
      'ghazala_set_room_seat_capacity',
      params: {'p_room_id': roomId, 'p_max_seats': maxSeats},
    );
    return (result as num).toInt();
  }

  Future<List<Map<String, dynamic>>> fetchRoomModerators(String roomId) async {
    final rows = await _client
        .from('room_moderators')
        .select('user_id,can_mute_chat,can_kick_users,can_lock_room,can_change_background,can_clear_chat,appointed_at')
        .eq('room_id', roomId)
        .order('appointed_at');
    final moderators = (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    final profiles = await fetchSeatProfiles(
      moderators.map((row) => {'user_id': row['user_id']}).toList(),
    );
    return moderators.map((row) {
      final profile = profiles[row['user_id'].toString()] ?? {};
      return {
        ...row,
        'display_name': profile['display_name'] ?? 'عضو',
        'avatar_url': profile['avatar_url'],
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> fetchRoomModeratorCandidates(
    String roomId,
  ) async {
    final moderators = await fetchRoomModerators(roomId);
    final appointed = moderators
        .map((row) => row['user_id']?.toString())
        .whereType<String>()
        .toSet();
    final seats = await fetchOccupiedRoomSeats(roomId);
    final candidates = seats
        .where((seat) {
          final id = seat['user_id']?.toString();
          return id != null && id != currentUserId && !appointed.contains(id);
        })
        .toList();
    final profiles = await fetchSeatProfiles(candidates);
    return candidates.map((seat) {
      final id = seat['user_id'].toString();
      return {
        ...seat,
        'display_name': profiles[id]?['display_name'] ?? 'عضو',
        'avatar_url': profiles[id]?['avatar_url'],
      };
    }).toList();
  }

  Future<bool> assignRoomModerator(
    String roomId,
    String userId, {
    required bool canMuteChat,
    required bool canKickUsers,
    required bool canLockRoom,
    required bool canChangeBackground,
    required bool canClearChat,
  }) async {
    final result = await _client.rpc(
      'ghazala_assign_room_moderator',
      params: {
        'p_room_id': roomId,
        'p_user_id': userId,
        'p_can_mute_chat': canMuteChat,
        'p_can_kick_users': canKickUsers,
        'p_can_lock_room': canLockRoom,
        'p_can_change_background': canChangeBackground,
        'p_can_clear_chat': canClearChat,
      },
    );
    return result == true;
  }

  Future<bool> removeRoomModerator(String roomId, String userId) async {
    final result = await _client.rpc(
      'ghazala_remove_room_moderator',
      params: {'p_room_id': roomId, 'p_user_id': userId},
    );
    return result == true;
  }


  /// Creates a voice room through the existing server-side room contract.
  /// The server remains responsible for room limits and authorization.
  Future<Map<String, dynamic>> createVoiceRoom({
    required String title,
    required String description,
    required int maxSeats,
  }) async {
    final userId = currentUserId;
    if (userId == null) throw StateError('authentication_required');
    const platformRoomTitles = ['وكالة غزالة للموسيقى', 'وكالة غزالة للقرآن الكريم'];
    final existing = await _client
        .from('rooms')
        .select('id,title,room_code')
        .eq('owner_id', userId)
        .eq('status', 'live');
    final hasActiveRoom = (existing as List).any((row) =>
        !platformRoomTitles.contains((row['title'] ?? '').toString().trim()));
    if (hasActiveRoom) throw StateError('owner_already_has_live_room');

    final created = await _client.rpc('ghazala_create_room_with_mode', params: {
      'p_title': title.trim(),
      'p_description': description.trim(),
      'p_visibility': 'public',
      'p_max_seats': maxSeats,
      'p_language': 'ar',
      'p_room_mode': 'voice',
    });
    final roomId = created is String
        ? created
        : created is Map
            ? created['id']?.toString()
            : null;
    if (roomId == null || roomId.isEmpty) {
      throw StateError('room_creation_missing_id');
    }

    // The owner starts in seat one, matching the existing web room flow.
    try {
      await claimRoomSeat(roomId, 1);
    } catch (_) {
      // Match the existing web flow: room creation succeeds even if the
      // owner's automatic seat claim needs to be retried from the room UI.
    }
    final row = await _client
        .from('rooms')
        .select('id,room_code,title,description,room_image_url,room_mode,max_seats')
        .eq('id', roomId)
        .single();
    return Map<String, dynamic>.from(row as Map);
  }

}
