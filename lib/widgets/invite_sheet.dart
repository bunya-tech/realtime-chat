import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api.dart';
import '../core/theme.dart';

/// شيت كود الدعوة: الكود + نسخ + عدد الأعضاء.
Future<void> showInviteSheet(BuildContext context, Group group) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    backgroundColor: B.card,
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'كود الدعوة',
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: B.navy),
          ),
          const SizedBox(height: 6),
          Text(
            'ابعت الكود ده لأي حد عايز يدخل مجموعة «${widget.group.name}».',
            style: const TextStyle(
                fontFamily: 'Cairo', fontSize: 13.5, color: B.muted),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              color: B.paper,
              borderRadius: BorderRadius.circular(B.r16),
              border: Border.all(color: B.line),
            ),
            child: Center(
              child: Text(
                widget.group.inviteCode,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 6,
                  color: B.blue,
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
              style: const TextStyle(
                  fontFamily: 'Cairo', fontSize: 12.5, color: B.faint),
            ),
          ),
        ],
      ),
    );
  }
}
