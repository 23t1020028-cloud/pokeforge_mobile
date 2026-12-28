import '../core/constants.dart';
import '../models/database_models.dart';

/// Tính chỉ số thực tế theo công thức Pokémon RPG tiêu chuẩn (Level, IV, EV, Nature).
/// Port trực tiếp từ `app/services/stat_calculator.py` (dùng toán nguyên tránh sai số float).
class StatCalculator {
  static int calcHp(int base, int iv, int ev, int level) {
    if (base == 1) return 1; // Shedinja luôn có 1 HP
    return ((2 * base + iv + (ev ~/ 4)) * level) ~/ 100 + level + 10;
  }

  static int calcOther(
    int base,
    int iv,
    int ev,
    int level, {
    int modifierPercent = 100,
  }) {
    final inner = ((2 * base + iv + (ev ~/ 4)) * level) ~/ 100 + 5;
    return (inner * modifierPercent) ~/ 100;
  }

  static int natureModifier(
    String stat, {
    String? increased,
    String? decreased,
  }) {
    if (increased != null && decreased != null && increased == decreased) {
      return 100;
    }
    if (stat == increased) return 110;
    if (stat == decreased) return 90;
    return 100;
  }

  static void validateEvs(Map<String, int> evs) {
    var total = 0;
    for (final entry in evs.entries) {
      if (!AppConstants.statKeys.contains(entry.key)) {
        throw ArgumentError('Chỉ số không hợp lệ: ${entry.key}');
      }
      if (entry.value < 0 || entry.value > AppConstants.maxEvPerStat) {
        throw ArgumentError(
          'EV ${entry.key} phải từ 0 đến ${AppConstants.maxEvPerStat}',
        );
      }
      total += entry.value;
    }
    if (total > AppConstants.maxEvTotal) {
      throw ArgumentError(
        'Tổng EV không được vượt quá ${AppConstants.maxEvTotal}',
      );
    }
  }

  static void validateIvs(Map<String, int> ivs) {
    for (final entry in ivs.entries) {
      if (!AppConstants.statKeys.contains(entry.key)) {
        throw ArgumentError('Chỉ số không hợp lệ: ${entry.key}');
      }
      if (entry.value < 0 || entry.value > AppConstants.maxIv) {
        throw ArgumentError('IV ${entry.key} phải từ 0 đến ${AppConstants.maxIv}');
      }
    }
  }

  static Map<String, int> calculateStats({
    required Map<String, int> baseStats,
    required int level,
    required Map<String, int> evs,
    required Map<String, int> ivs,
    NatureModel? nature,
  }) {
    final result = <String, int>{};
    for (final stat in AppConstants.statKeys) {
      final base = baseStats[stat] ?? 0;
      final ev = evs[stat] ?? 0;
      final iv = ivs[stat] ?? AppConstants.maxIv;
      if (stat == 'hp') {
        result[stat] = calcHp(base, iv, ev, level);
      } else {
        result[stat] = calcOther(
          base,
          iv,
          ev,
          level,
          modifierPercent: natureModifier(
            stat,
            increased: nature?.increasedStat,
            decreased: nature?.decreasedStat,
          ),
        );
      }
    }
    return result;
  }

  /// Trả về giới hạn EV tối đa có thể tăng cho một chỉ số mà không vượt quá 510 tổng.
  static int maxAllowedEvForStat(Map<String, int> currentEvs, String stat) {
    final otherSum = currentEvs.entries
        .where((e) => e.key != stat)
        .fold<int>(0, (sum, e) => sum + e.value);
    final remaining = AppConstants.maxEvTotal - otherSum;
    final capped = remaining < AppConstants.maxEvPerStat
        ? remaining
        : AppConstants.maxEvPerStat;
    // Làm tròn xuống bội số 4
    return (capped ~/ AppConstants.evStep) * AppConstants.evStep;
  }
}
