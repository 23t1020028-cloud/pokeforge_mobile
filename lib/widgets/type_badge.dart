import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';

class TypeBadge extends StatelessWidget {
  final String type;
  final bool compact;

  const TypeBadge({super.key, required this.type, this.compact = false});

  static IconData _iconForType(String type) {
    switch (type.toLowerCase()) {
      case 'normal':
        return Icons.circle_outlined;
      case 'fire':
        return Icons.local_fire_department_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'electric':
        return Icons.bolt_rounded;
      case 'grass':
        return Icons.eco_rounded;
      case 'ice':
        return Icons.ac_unit_rounded;
      case 'fighting':
        return Icons.sports_mma_rounded;
      case 'poison':
        return Icons.science_rounded;
      case 'ground':
        return Icons.terrain_rounded;
      case 'flying':
        return Icons.air_rounded;
      case 'psychic':
        return Icons.psychology_rounded;
      case 'bug':
        return Icons.bug_report_rounded;
      case 'rock':
        return Icons.landscape_rounded;
      case 'ghost':
        return Icons.visibility_off_rounded;
      case 'dragon':
        return Icons.whatshot_rounded;
      case 'dark':
        return Icons.dark_mode_rounded;
      case 'steel':
        return Icons.shield_rounded;
      case 'fairy':
        return Icons.auto_awesome_rounded;
      default:
        return Icons.label_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppConstants.typeColor(type);
    final fg = AppTheme.onColoredBg(bg);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: 0.35),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _iconForType(type),
            color: fg,
            size: compact ? 11 : 13,
          ),
          SizedBox(width: compact ? 3 : 4),
          Text(
            AppConstants.titleCase(type),
            style: TextStyle(
              color: fg,
              fontSize: compact ? 10 : 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
