import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';

class StatBar extends StatelessWidget {
  final String label;
  final int value;
  final int maxValue;
  final String? modifier; // '+' hoặc '-'

  const StatBar({
    super.key,
    required this.label,
    required this.value,
    this.maxValue = 180,
    this.modifier,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (value / maxValue).clamp(0.0, 1.0);
    final barColor = AppConstants.statColor(value);
    final modColor = modifier == '+'
        ? AppTheme.emerald(context)
        : modifier == '-'
            ? AppTheme.danger(context)
            : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            child: Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: modColor ??
                        Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.78),
                  ),
                ),
                if (modifier != null && modifier!.isNotEmpty)
                  Text(
                    modifier!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: modColor,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              '$value',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
