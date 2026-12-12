import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/config.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/watcher.dart';
import '../main.dart';
import '../widgets/avatar.dart';
import '../widgets/empty_state.dart';
import '../widgets/invite_sheet.dart';
import '../widgets/soft_card.dart';
import 'chat_screen.dart';
import 'name_screen.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  late Future<List<Group>> _future;

  @override
  void initState() {
    super.initState();
    _future = Api.myGroups(Store.deviceId);
  }

  void _reload() {
    setState(() => _future = Api.myGroups(Store.deviceId));
  }

  Future<void> _openChat(Group group) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(group: group)),
    );
    _reload();
  }

  Future<String?> _askText({
    required String title,
    required String hint,
    bool upper = false,
  }) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization:
              upper ? TextCapitalization.characters : TextCapitalization.none,
          textDirection: upper ? TextDirection.ltr : null,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            child: const Text('تم'),
          ),
        ],
      ),
    );
    return value;
  }

  Future<void> _createGroup() async {
    final name = await _askText(title: 'مجموعة جديدة', hint: 'اسم المجموعة');
    if (name == null || name.isEmpty) return;
    try {
      final group = await Api.createGroup(
        name: name,
        deviceId: Store.deviceId,
        displayName: Store.displayName,
      );
      if (!mounted) return;
      await showInviteSheet(context, group);
      if (!mounted) return;
      await _openChat(group);
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _joinGroup() async {
    final code =
        await _askText(title: 'دخول بكود دعوة', hint: 'ABC123', upper: true);
    if (code == null || code.isEmpty) return;
    try {
      final group = await Api.findGroupByCode(code);
      if (!mounted) return;
      if (group == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مفيش مجموعة بالكود ده')),
        );
        return;
      }
      await Api.joinGroup(
        groupId: group.id,
        deviceId: Store.deviceId,
        displayName: Store.displayName,
      );
      if (!mounted) return;
      await _openChat(group);
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _changeName() async {
    final controller = TextEditingController(text: Store.displayName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('اسمك'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await Store.setDisplayName(name);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const NameScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: B.s16),
            child: GestureDetector(
              onTap: _changeName,
              child: InitialsAvatar(name: Store.displayName, size: 38),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createGroup,
        backgroundColor: B.blue,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(B.r16),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('مجموعة جديدة',
            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        color: B.blue,
        onRefresh: () async => _reload(),
        child: FutureBuilder<List<Group>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return EmptyState(
                icon: Icons.wifi_off_rounded,
                title: 'مش قادر أجيب المجموعات',
                subtitle: 'اتأكد من النت واسحب لتحت للتحديث.',
                action: OutlinedButton(
                  onPressed: _reload,
                  child: const Text('حاول تاني'),
                ),
              );
            }
            final groups = snapshot.data ?? [];
            if (groups.isNotEmpty) Watcher.instance.start(groups);
            if (groups.isEmpty) {
              return EmptyState(
                icon: Icons.forum_outlined,
                title: 'مفيش مجموعات لسه',
                subtitle:
                    'اعمل مجموعة جديدة وابعت كود الدعوة لأصحابك، أو ادخل بكود جالك.',
                action: FilledButton.icon(
                  onPressed: _joinGroup,
                  icon: const Icon(Icons.link_rounded, size: 20),
                  label: const Text('دخول بكود دعوة'),
                  style:
                      FilledButton.styleFrom(minimumSize: const Size(240, 50)),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(B.s16, B.s16, B.s16, 96),
              itemCount: groups.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: B.s8),
              itemBuilder: (context, i) {
                if (i == groups.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: B.s8),
                    child: TextButton.icon(
                      onPressed: _joinGroup,
                      icon: const Icon(Icons.link_rounded, size: 18),
                      label: const Text('دخول بكود دعوة'),
                    ),
                  );
                }
                final g = groups[i];
                return ValueListenableBuilder<Map<String, int>>(
                  valueListenable: Watcher.instance.unread,
                  builder: (context, counts, _) {
                    final unread = counts[g.id] ?? 0;
                    return SoftCard(
                      onTap: () => _openChat(g),
                      child: Row(
                        children: [
                          InitialsAvatar(name: g.name, size: 48),
                          const SizedBox(width: B.s16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'كود الدعوة ${g.inviteCode}',
                                  textDirection: TextDirection.rtl,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (unread > 0)
                            Container(
                              margin:
                                  const EdgeInsetsDirectional.only(start: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: B.blue,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$unread',
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          else
                            const Icon(Icons.chevron_left_rounded,
                                color: B.faint),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}
