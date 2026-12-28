import 'package:flutter/material.dart';
import '../core/constants.dart';

class TypeBadge extends StatelessWidget {
  final String type;
  final bool compact;

  const TypeBadge({super.key, required this.type, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final color = AppConstants.typeColor(type);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        AppConstants.titleCase(type),
        style: TextStyle(
          color: Colors.white,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
          shadows: const [
            Shadow(color: Colors.black38, blurRadius: 2, offset: Offset(0, 1)),
          ],
        ),
      ),
    );
  }
}
