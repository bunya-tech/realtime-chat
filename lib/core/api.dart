import 'dart:io';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

/// كل التعامل مع قاعدة البيانات في مكان واحد.
class Api {
  static SupabaseClient get db => Supabase.instance.client;

  static const _groups = 'chat_groups';
  static const _members = 'chat_members';
  static const _messages = 'chat_messages';
  static const _locations = 'chat_locations';
  static const voiceBucket = 'voice-notes';

  // ---------- المجموعات ----------

  static Future<List<Group>> myGroups(String deviceId) async {
    final rows = await db
        .from(_members)
        .select('group_id, chat_groups(id, name, invite_code, created_at)')
        .eq('device_id', deviceId);
    final list = <Group>[];
    for (final row in (rows as List)) {
      final g = row['chat_groups'];
      if (g is Map) list.add(Group.fromMap(Map<String, dynamic>.from(g)));
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static String newInviteCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(6, (_) => alphabet[r.nextInt(alphabet.length)]).join();
  }

  static Future<Group> createGroup({
    required String name,
    required String deviceId,
    required String displayName,
  }) async {
    final row = await db
        .from(_groups)
        .insert({
          'name': name.trim(),
          'invite_code': newInviteCode(),
          'created_by': deviceId,
        })
        .select()
        .single();
    final group = Group.fromMap(row);
    await joinGroup(
        groupId: group.id, deviceId: deviceId, displayName: displayName);
    return group;
  }

  static Future<Group?> findGroupByCode(String code) async {
    final rows = await db
        .from(_groups)
        .select()
        .eq('invite_code', code.trim().toUpperCase())
        .limit(1);
    final list = rows as List;
    if (list.isEmpty) return null;
    return Group.fromMap(Map<String, dynamic>.from(list.first as Map));
  }

  static Future<void> joinGroup({
    required String groupId,
    required String deviceId,
    required String displayName,
  }) async {
    await db.from(_members).upsert({
      'group_id': groupId,
      'device_id': deviceId,
      'display_name': displayName,
    }, onConflict: 'group_id,device_id');
  }

  static Future<int> memberCount(String groupId) async {
    final rows = await db.from(_members).select('id').eq('group_id', groupId);
    return (rows as List).length;
  }

  // ---------- الرسايل ----------

  static Stream<List<Message>> messages(String groupId) {
    return db
        .from(_messages)
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('created_at')
        .map((rows) => rows.map((r) => Message.fromMap(r)).toList());
  }

  /// بث لكل رسايل مجموعاتي (للإشعارات والعدادات).
  static Stream<List<Message>> messagesOfGroups(List<String> groupIds) {
    return db
        .from(_messages)
        .stream(primaryKey: ['id'])
        .inFilter('group_id', groupIds)
        .order('created_at')
        .map((rows) => rows.map((r) => Message.fromMap(r)).toList());
  }

  static Future<void> sendText({
    required String groupId,
    required String deviceId,
    required String senderName,
    required String body,
  }) async {
    await db.from(_messages).insert({
      'group_id': groupId,
      'device_id': deviceId,
      'sender_name': senderName,
      'body': body.trim(),
      'kind': 'text',
    });
  }

  static Future<String> uploadVoice(File file) async {
    final path =
        'voice/${DateTime.now().millisecondsSinceEpoch}_${file.uri.pathSegments.last}';
    await db.storage.from(voiceBucket).upload(path, file,
        fileOptions: const FileOptions(contentType: 'audio/mp4'));
    return db.storage.from(voiceBucket).getPublicUrl(path);
  }

  static Future<void> sendVoice({
    required String groupId,
    required String deviceId,
    required String senderName,
    required String url,
    required int durationMs,
  }) async {
    await db.from(_messages).insert({
      'group_id': groupId,
      'device_id': deviceId,
      'sender_name': senderName,
      'body': 'رسالة صوتية',
      'kind': 'voice',
      'media_url': url,
      'duration_ms': durationMs,
    });
  }

  static Future<int> unreadCount(String groupId, String deviceId,
      DateTime? lastRead) async {
    var q = db
        .from(_messages)
        .select('id')
        .eq('group_id', groupId)
        .neq('device_id', deviceId);
    if (lastRead != null) {
      q = q.gt('created_at', lastRead.toUtc().toIso8601String());
    }
    final rows = await q;
    return (rows as List).length;
  }

  // ---------- المواقع ----------

  static Future<void> shareLocation({
    required String groupId,
    required String deviceId,
    required String displayName,
    required double lat,
    required double lon,
  }) async {
    await db.from(_locations).upsert({
      'group_id': groupId,
      'device_id': deviceId,
      'display_name': displayName,
      'lat': lat,
      'lon': lon,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'group_id,device_id');
  }

  static Future<void> stopSharing(String groupId, String deviceId) async {
    await db
        .from(_locations)
        .delete()
        .eq('group_id', groupId)
        .eq('device_id', deviceId);
  }

  static Stream<List<MemberLocation>> locations(String groupId) {
    return db
        .from(_locations)
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .map((rows) => rows.map((r) => MemberLocation.fromMap(r)).toList());
  }
}

class Group {
  final String id;
  final String name;
  final String inviteCode;
  final DateTime createdAt;

  Group({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.createdAt,
  });

  factory Group.fromMap(Map<String, dynamic> m) => Group(
        id: m['id'] as String,
        name: (m['name'] ?? '') as String,
        inviteCode: (m['invite_code'] ?? '') as String,
        createdAt: DateTime.tryParse('${m['created_at']}')?.toLocal() ??
            DateTime.now(),
      );
}

class Message {
  final String id;
  final String groupId;
  final String deviceId;
  final String senderName;
  final String body;
  final String kind;
  final String? mediaUrl;
  final int durationMs;
  final DateTime createdAt;

  Message({
    required this.id,
    required this.groupId,
    required this.deviceId,
    required this.senderName,
    required this.body,
    required this.kind,
    required this.mediaUrl,
    required this.durationMs,
    required this.createdAt,
  });

  bool get isVoice => kind == 'voice' && (mediaUrl ?? '').isNotEmpty;

  factory Message.fromMap(Map<String, dynamic> m) => Message(
        id: '${m['id']}',
        groupId: '${m['group_id']}',
        deviceId: (m['device_id'] ?? '') as String,
        senderName: (m['sender_name'] ?? '') as String,
        body: (m['body'] ?? '') as String,
        kind: (m['kind'] ?? 'text') as String,
        mediaUrl: m['media_url'] as String?,
        durationMs: (m['duration_ms'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.tryParse('${m['created_at']}')?.toLocal() ??
            DateTime.now(),
      );
}

class MemberLocation {
  final String deviceId;
  final String displayName;
  final double lat;
  final double lon;
  final DateTime updatedAt;

  MemberLocation({
    required this.deviceId,
    required this.displayName,
    required this.lat,
    required this.lon,
    required this.updatedAt,
  });

  factory MemberLocation.fromMap(Map<String, dynamic> m) => MemberLocation(
        deviceId: '${m['device_id']}',
        displayName: (m['display_name'] ?? '') as String,
        lat: (m['lat'] as num).toDouble(),
        lon: (m['lon'] as num).toDouble(),
        updatedAt: DateTime.tryParse('${m['updated_at']}')?.toLocal() ??
            DateTime.now(),
      );
}
