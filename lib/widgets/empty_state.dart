import 'package:flutter/material.dart';

import '../core/theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: B.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0x142A5BD7),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: B.blue),
            ),
            const SizedBox(height: B.s16),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: B.navy)),
            const SizedBox(height: B.s8),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13.5,
                    height: 1.6,
                    color: B.muted)),
            if (action != null) ...[
              const SizedBox(height: B.s24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
