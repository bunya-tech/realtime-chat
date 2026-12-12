import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/config.dart';
import '../core/store.dart';
import '../core/watcher.dart';
import '../main.dart';
import '../widgets/invite_sheet.dart';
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

  Future<void> _createGroup() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('مجموعة جديدة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'اسم المجموعة'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, controller.text.trim()),
            child: const Text('إنشاء'),
          ),
        ],
      ),
    );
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
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('دخول بكود دعوة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(hintText: 'ABC123'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, controller.text.trim()),
            child: const Text('دخول'),
          ),
        ],
      ),
    );
    if (code == null || code.isEmpty) return;
    try {
      final group = await Api.findGroupByCode(code);
      if (!mounted) return;
      if (group == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('مفيش مجموعة بالكود ده',
                textDirection: TextDirection.rtl),
            behavior: SnackBarBehavior.floating,
          ),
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
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: [
          IconButton(
            tooltip: 'دخول بكود',
            onPressed: _joinGroup,
            icon: const Icon(Icons.link_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'name') _changeName();
              if (v == 'refresh') _reload();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'refresh', child: Text('تحديث')),
              PopupMenuItem(value: 'name', child: Text('تغيير الاسم')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createGroup,
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('مجموعة جديدة'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<List<Group>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _Message(
                icon: Icons.wifi_off_rounded,
                title: 'مش قادر أجيب المجموعات',
                subtitle: 'اتأكد من النت واسحب لتحت للتحديث.',
              );
            }
            final groups = snapshot.data ?? [];
            if (groups.isNotEmpty) Watcher.instance.start(groups);
            if (groups.isEmpty) {
              return _Message(
                icon: Icons.forum_outlined,
                title: 'مفيش مجموعات لسه',
                subtitle: 'اعمل مجموعة جديدة، أو ادخل بكود دعوة من فوق.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: groups.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final g = groups[i];
                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openChat(g),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.groups_rounded,
                                color: scheme.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF15201D),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'كود الدعوة: ${g.inviteCode}',
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF7B8B86),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ValueListenableBuilder<Map<String, int>>(
                            valueListenable: Watcher.instance.unread,
                            builder: (context, counts, _) {
                              final n = counts[g.id] ?? 0;
                              if (n == 0) {
                                return const Icon(Icons.chevron_left_rounded,
                                    color: Color(0xFFB6C2BE));
                              }
                              return Container(
                                margin: const EdgeInsetsDirectional.only(
                                    start: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$n',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(top: 120, left: 32, right: 32),
      children: [
        Icon(icon, size: 48, color: const Color(0xFFB6C2BE)),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: Color(0xFF7B8B86)),
        ),
      ],
    );
  }
}
