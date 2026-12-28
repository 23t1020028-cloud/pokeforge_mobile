import '../core/constants.dart';
import '../core/type_matrix.dart';

class DefensiveClassification {
  final List<String> doubleWeaknesses;
  final List<String> weaknesses;
  final List<String> resistances;
  final List<String> doubleResistances;
  final List<String> immunities;

  const DefensiveClassification({
    required this.doubleWeaknesses,
    required this.weaknesses,
    required this.resistances,
    required this.doubleResistances,
    required this.immunities,
  });
}

class AttackSummary {
  final List<String> superEffective;
  final List<String> notVeryEffective;
  final List<String> noEffect;

  const AttackSummary({
    required this.superEffective,
    required this.notVeryEffective,
    required this.noEffect,
  });
}

/// Port trực tiếp từ `app/services/type_calculator.py`.
class TypeCalculator {
  static double multiplier(String attackType, List<String> defenderTypes) {
    var result = 1.0;
    for (final d in defenderTypes) {
      result *= TypeMatrix.get(attackType, d);
    }
    return result;
  }

  static Map<String, double> defensiveProfile(List<String> defenderTypes) {
    return {
      for (final a in AppConstants.types) a: multiplier(a, defenderTypes),
    };
  }

  static DefensiveClassification classify(Map<String, double> profile) {
    final dw = <String>[];
    final w = <String>[];
    final r = <String>[];
    final dr = <String>[];
    final imm = <String>[];

    profile.forEach((type, mult) {
      if (mult >= 4.0) {
        dw.add(type);
      } else if (mult == 2.0) {
        w.add(type);
      } else if (mult == 0.5) {
        r.add(type);
      } else if (mult > 0 && mult <= 0.25) {
        dr.add(type);
      } else if (mult == 0.0) {
        imm.add(type);
      }
    });

    return DefensiveClassification(
      doubleWeaknesses: dw,
      weaknesses: w,
      resistances: r,
      doubleResistances: dr,
      immunities: imm,
    );
  }

  static AttackSummary attackSummary(String attackType) {
    final se = <String>[];
    final nve = <String>[];
    final noEff = <String>[];
    for (final d in AppConstants.types) {
      final m = TypeMatrix.get(attackType, d);
      if (m > 1.0) {
        se.add(d);
      } else if (m > 0 && m < 1.0) {
        nve.add(d);
      } else if (m == 0.0) {
        noEff.add(d);
      }
    }
    return AttackSummary(
      superEffective: se,
      notVeryEffective: nve,
      noEffect: noEff,
    );
  }
}
