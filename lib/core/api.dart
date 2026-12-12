import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

/// كل التعامل مع قاعدة البيانات في مكان واحد.
class Api {
  static SupabaseClient get db => Supabase.instance.client;

  static const _groups = 'chat_groups';
  static const _members = 'chat_members';
  static const _messages = 'chat_messages';

  /// المجموعات اللي الجهاز ده عضو فيها.
  static Future<List<Group>> myGroups(String deviceId) async {
    final rows = await db
        .from(_members)
        .select('group_id, chat_groups(id, name, invite_code, created_at)')
        .eq('device_id', deviceId);
    final list = <Group>[];
    for (final row in (rows as List)) {
      final g = row['chat_groups'];
      if (g is Map) {
        list.add(Group.fromMap(Map<String, dynamic>.from(g)));
      }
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
    await db.from(_members).upsert({
      'group_id': group.id,
      'device_id': deviceId,
      'display_name': displayName,
    }, onConflict: 'group_id,device_id');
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

  static Future<void> leaveGroup(String groupId, String deviceId) async {
    await db
        .from(_members)
        .delete()
        .eq('group_id', groupId)
        .eq('device_id', deviceId);
  }

  /// رسايل المجموعة لحظيًا (Realtime).
  static Stream<List<Message>> messages(String groupId) {
    return db
        .from(_messages)
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('created_at')
        .map((rows) => rows.map((r) => Message.fromMap(r)).toList());
  }

  static Future<void> send({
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
    });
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
  final DateTime createdAt;

  Message({
    required this.id,
    required this.groupId,
    required this.deviceId,
    required this.senderName,
    required this.body,
    required this.createdAt,
  });

  factory Message.fromMap(Map<String, dynamic> m) => Message(
        id: '${m['id']}',
        groupId: '${m['group_id']}',
        deviceId: (m['device_id'] ?? '') as String,
        senderName: (m['sender_name'] ?? '') as String,
        body: (m['body'] ?? '') as String,
        createdAt: DateTime.tryParse('${m['created_at']}')?.toLocal() ??
            DateTime.now(),
      );
}
