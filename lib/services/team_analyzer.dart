import '../core/constants.dart';
import '../core/type_matrix.dart';
import '../models/database_models.dart';
import '../models/pokemon_model.dart';
import '../models/team_model.dart';
import 'stat_calculator.dart';
import 'type_calculator.dart';

class DefensiveRow {
  final String type;
  final int weak;
  final int resist;
  final int immune;

  const DefensiveRow({
    required this.type,
    required this.weak,
    required this.resist,
    required this.immune,
  });
}

class SuggestedPokemon {
  final PokemonModel pokemon;
  final double score;
  final List<String> reasons;

  const SuggestedPokemon({
    required this.pokemon,
    required this.score,
    required this.reasons,
  });
}

class TeamAnalysisResult {
  final int size;
  final List<DefensiveRow> defensive;
  final List<String> problemTypes;
  final List<String> coveredTypes;
  final List<String> uncoveredTypes;
  final Map<String, int> moveTypeCounts;
  final Map<String, double> statAvg;
  final int physicalCount;
  final int specialCount;
  final int mixedCount;
  final int fastCount;
  final List<String> warnings;
  final List<SuggestedPokemon> suggestions;

  const TeamAnalysisResult({
    required this.size,
    required this.defensive,
    required this.problemTypes,
    required this.coveredTypes,
    required this.uncoveredTypes,
    required this.moveTypeCounts,
    required this.statAvg,
    required this.physicalCount,
    required this.specialCount,
    required this.mixedCount,
    required this.fastCount,
    required this.warnings,
    required this.suggestions,
  });
}

/// Port trực tiếp từ `app/services/team_analyzer.py`.
class TeamAnalyzer {
  static TeamAnalysisResult analyze({
    required List<TeamPokemonModel> members,
    required PokemonModel? Function(int id) resolvePokemon,
    required MoveModel? Function(String name) resolveMove,
    required NatureModel? Function(String name) resolveNature,
    List<PokemonModel> candidates = const [],
  }) {
    final resolved = <({
      PokemonModel pokemon,
      Map<String, int> stats,
      List<MoveModel> moves,
    })>[];

    for (final m in members) {
      final p = resolvePokemon(m.pokemonId);
      if (p == null) continue;
      final nature = resolveNature(m.nature);
      final stats = StatCalculator.calculateStats(
        baseStats: p.baseStats,
        level: m.level,
        evs: m.evs,
        ivs: m.ivs,
        nature: nature,
      );
      final moves = m.moves
          .map(resolveMove)
          .whereType<MoveModel>()
          .toList(growable: false);
      resolved.add((pokemon: p, stats: stats, moves: moves));
    }

    final n = resolved.length;
    final profiles = resolved
        .map((r) => TypeCalculator.defensiveProfile(r.pokemon.types))
        .toList();

    final defensive = <DefensiveRow>[];
    final problemTypes = <String>[];

    for (final t in AppConstants.types) {
      var weak = 0;
      var resist = 0;
      var immune = 0;
      for (final p in profiles) {
        final mult = p[t] ?? 1.0;
        if (mult > 1.0) weak++;
        if (mult > 0 && mult < 1.0) resist++;
        if (mult == 0.0) immune++;
      }
      defensive.add(
        DefensiveRow(type: t, weak: weak, resist: resist, immune: immune),
      );
      if (weak >= 3 || (weak >= 2 && weak - resist - immune >= 2)) {
        problemTypes.add(t);
      }
    }

    // Coverage tấn công từ move thực tế
    final moveTypeCounts = <String, int>{};
    final teamAttackTypes = <String>{};
    for (final r in resolved) {
      final own = r.moves
          .where((mv) => AppConstants.damagingCategories.contains(mv.category))
          .map((mv) => mv.type)
          .toSet();
      for (final t in own) {
        moveTypeCounts[t] = (moveTypeCounts[t] ?? 0) + 1;
        teamAttackTypes.add(t);
      }
    }

    final covered = <String>[];
    final uncovered = <String>[];
    for (final d in AppConstants.types) {
      if (teamAttackTypes.any((a) => TypeMatrix.get(a, d) > 1.0)) {
        covered.add(d);
      } else {
        uncovered.add(d);
      }
    }

    // Trung bình chỉ số thực tế
    final statAvg = <String, double>{};
    for (final s in AppConstants.statKeys) {
      if (n == 0) {
        statAvg[s] = 0;
      } else {
        final sum = resolved.fold<int>(0, (acc, r) => acc + (r.stats[s] ?? 0));
        statAvg[s] = double.parse((sum / n).toStringAsFixed(1));
      }
    }

    // Cân bằng Physical / Special / Speed
    var physical = 0;
    var special = 0;
    var mixed = 0;
    var fast = 0;
    final typeFreq = <String, int>{};

    for (final r in resolved) {
      var phys = r.moves.where((mv) => mv.category == 'physical').length;
      var spec = r.moves.where((mv) => mv.category == 'special').length;
      if (phys == 0 && spec == 0) {
        phys = r.pokemon.baseStats['attack'] ?? 0;
        spec = r.pokemon.baseStats['special_attack'] ?? 0;
        if ((phys - spec).abs() <= 10) {
          mixed++;
        } else if (phys > spec) {
          physical++;
        } else {
          special++;
        }
      } else if (phys > spec) {
        physical++;
      } else if (spec > phys) {
        special++;
      } else {
        mixed++;
      }

      if ((r.pokemon.baseStats['speed'] ?? 0) >= 100) fast++;
      for (final t in r.pokemon.types) {
        typeFreq[t] = (typeFreq[t] ?? 0) + 1;
      }
    }

    final warnings = <String>[];
    if (n == 0) {
      warnings.add('Đội hình chưa có Pokémon nào.');
    }
    for (final d in defensive) {
      if (problemTypes.contains(d.type)) {
        warnings.add(
          'Có ${d.weak} Pokémon yếu trước hệ ${AppConstants.titleCase(d.type)}.',
        );
      }
    }
    if (n >= 3 && fast == 0) {
      warnings.add('Đội hình thiếu Pokémon có Speed cao (base Speed ≥ 100).');
    }
    if (n >= 3 && special == 0) {
      warnings.add('Đội hình thiếu Special Attacker.');
    }
    if (n >= 3 && physical == 0) {
      warnings.add('Đội hình thiếu Physical Attacker.');
    }
    typeFreq.forEach((t, count) {
      if (count >= 3) {
        warnings.add(
          'Có $count Pokémon cùng mang hệ ${AppConstants.titleCase(t)} (trùng hệ nhiều).',
        );
      }
    });
    if (teamAttackTypes.isNotEmpty && uncovered.isNotEmpty) {
      warnings.add(
        'Chưa có chiêu siêu hiệu quả lên: ${uncovered.map(AppConstants.titleCase).join(', ')}.',
      );
    }
    if (n > 0 && teamAttackTypes.isEmpty) {
      warnings.add(
        'Chưa chọn chiêu thức gây sát thương nên chưa phân tích được Type Coverage.',
      );
    }

    final suggestions = _suggest(
      inTeamIds: resolved.map((r) => r.pokemon.id).toSet(),
      candidates: candidates,
      problemTypes: problemTypes,
      uncovered: teamAttackTypes.isNotEmpty ? uncovered : const [],
      physical: physical,
      special: special,
      fast: fast,
    );

    return TeamAnalysisResult(
      size: n,
      defensive: defensive,
      problemTypes: problemTypes,
      coveredTypes: covered,
      uncoveredTypes: uncovered,
      moveTypeCounts: moveTypeCounts,
      statAvg: statAvg,
      physicalCount: physical,
      specialCount: special,
      mixedCount: mixed,
      fastCount: fast,
      warnings: warnings,
      suggestions: suggestions,
    );
  }

  static List<SuggestedPokemon> _suggest({
    required Set<int> inTeamIds,
    required List<PokemonModel> candidates,
    required List<String> problemTypes,
    required List<String> uncovered,
    required int physical,
    required int special,
    required int fast,
    int limit = 5,
  }) {
    if (inTeamIds.isEmpty || candidates.isEmpty) return const [];
    final results = <SuggestedPokemon>[];

    for (final c in candidates) {
      if (inTeamIds.contains(c.id)) continue;
      final prof = TypeCalculator.defensiveProfile(c.types);
      var score = 0.0;
      final reasons = <String>[];

      for (final t in problemTypes) {
        final mult = prof[t] ?? 1.0;
        if (mult == 0.0) {
          score += 3;
          reasons.add('Miễn nhiễm hệ ${AppConstants.titleCase(t)}');
        } else if (mult < 1.0) {
          score += 2;
          reasons.add('Kháng hệ ${AppConstants.titleCase(t)}');
        } else if (mult > 1.0) {
          score -= 2;
        }
      }

      final hit = uncovered
          .where((d) => c.types.any((a) => TypeMatrix.get(a, d) > 1.0))
          .toList();
      if (hit.isNotEmpty) {
        score += 1.5;
        reasons.add(
          'STAB đánh siêu hiệu quả ${hit.take(3).map(AppConstants.titleCase).join(', ')}',
        );
      }

      final atk = c.baseStats['attack'] ?? 0;
      final spa = c.baseStats['special_attack'] ?? 0;
      final spe = c.baseStats['speed'] ?? 0;
      if (special == 0 && spa > atk && spa >= 100) {
        score += 1;
        reasons.add('Bổ sung Special Attacker');
      }
      if (physical == 0 && atk > spa && atk >= 100) {
        score += 1;
        reasons.add('Bổ sung Physical Attacker');
      }
      if (fast == 0 && spe >= 100) {
        score += 1;
        reasons.add('Bổ sung Speed cao');
      }

      if (score > 0 && reasons.isNotEmpty) {
        results.add(SuggestedPokemon(pokemon: c, score: score, reasons: reasons));
      }
    }

    results.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byBst = b.pokemon.baseStatTotal.compareTo(a.pokemon.baseStatTotal);
      if (byBst != 0) return byBst;
      return a.pokemon.id.compareTo(b.pokemon.id);
    });
    return results.take(limit).toList();
  }
}
