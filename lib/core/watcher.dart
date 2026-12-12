import 'dart:async';
import 'package:flutter/foundation.dart';

import 'api.dart';
import 'notifications.dart';
import 'store.dart';

/// بيراقب رسايل كل مجموعاتي: عداد غير مقروء + إشعار لما رسالة توصل
/// وأنا مش فاتح الشات ده.
class Watcher {
  Watcher._();
  static final Watcher instance = Watcher._();

  StreamSubscription<List<Message>>? _sub;
  final Set<String> _seen = {};
  final Map<String, int> _unread = {};
  final Map<String, String> _names = {};
  bool _first = true;

  /// المجموعة المفتوحة دلوقتي (لو فيه).
  String? openGroupId;

  final ValueNotifier<Map<String, int>> unread =
      ValueNotifier<Map<String, int>>({});

  void start(List<Group> groups) {
    _sub?.cancel();
    _first = true;
    if (groups.isEmpty) {
      unread.value = {};
      return;
    }
    for (final g in groups) {
      _names[g.id] = g.name;
    }
    final ids = groups.map((g) => g.id).toList();
    _sub = Api.messagesOfGroups(ids).listen(_onMessages, onError: (_) {});
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  void _onMessages(List<Message> all) {
    final isFirst = _first;
    _first = false;
    for (final m in all) {
      if (!_seen.add(m.id)) continue;
      if (isFirst) continue; // الموجود قبل كده مش جديد
      if (m.deviceId == Store.deviceId) continue;
      if (openGroupId == m.groupId) continue;
      _unread[m.groupId] = (_unread[m.groupId] ?? 0) + 1;
      unread.value = Map.of(_unread);
      Notifications.showMessage(
        id: m.groupId.hashCode & 0x7fffffff,
        title: _names[m.groupId] ?? 'مجموعة',
        body: m.isVoice
            ? '${m.senderName}: رسالة صوتية'
            : '${m.senderName}: ${m.body}',
      );
    }
  }

  int countFor(String groupId) => _unread[groupId] ?? 0;

  void clear(String groupId) {
    if (_unread.remove(groupId) != null) {
      unread.value = Map.of(_unread);
    }
  }
}
