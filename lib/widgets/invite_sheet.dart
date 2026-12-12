import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api.dart';

/// شيت كود الدعوة: الكود + نسخ + عدد الأعضاء.
Future<void> showInviteSheet(BuildContext context, Group group) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => _InviteSheet(group: group),
  );
}

class _InviteSheet extends StatefulWidget {
  const _InviteSheet({required this.group});
  final Group group;

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  int? _members;

  @override
  void initState() {
    super.initState();
    Api.memberCount(widget.group.id).then((n) {
      if (mounted) setState(() => _members = n);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'كود الدعوة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'ابعت الكود ده لأي حد عايز يدخل مجموعة «${widget.group.name}».',
            style: const TextStyle(fontSize: 14, color: Color(0xFF5B6B66)),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F6F5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDDE7E4)),
            ),
            child: Center(
              child: Text(
                widget.group.inviteCode,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 6,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(
                  ClipboardData(text: widget.group.inviteCode));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('اتنسخ',
                      textDirection: TextDirection.rtl),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 20),
            label: const Text('انسخ الكود'),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              _members == null ? ' ' : 'الأعضاء: $_members',
              style: const TextStyle(fontSize: 13, color: Color(0xFF8A9A95)),
            ),
          ),
        ],
      ),
    );
  }
}
