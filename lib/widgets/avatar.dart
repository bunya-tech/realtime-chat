import 'package:flutter/material.dart';


/// أفاتار بالأحرف الأولى، لونه ثابت لكل اسم.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 46,
    this.ring = false,
  });

  final String name;
  final double size;
  final bool ring;

  static const _palette = [
    Color(0xFF2A5BD7),
    Color(0xFF1F7A5C),
    Color(0xFF8A5A2B),
    Color(0xFF6B4FA8),
    Color(0xFF0E6E7A),
  ];

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '؟';
    if (parts.length == 1) return parts.first.characters.first;
    return parts.first.characters.first + parts[1].characters.first;
  }

  Color get _color =>
      _palette[name.trim().hashCode.abs() % _palette.length];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: ring ? Border.all(color: _color, width: 2) : null,
      ),
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: _color,
        ),
      ),
    );
  }
}
