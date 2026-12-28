import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../models/team_model.dart';
import '../../providers/pokedex_provider.dart';
import '../../services/team_analyzer.dart';
import '../../widgets/pokemon_sprite.dart';
import '../../widgets/type_badge.dart';

class TeamAnalysisView extends StatelessWidget {
  final List<TeamPokemonModel> members;
  final ValueChanged<int>? onAddSuggested;

  const TeamAnalysisView({
    super.key,
    required this.members,
    this.onAddSuggested,
  });

  @override
  Widget build(BuildContext context) {
    final dex = context.watch<PokedexProvider>();
    final cs = Theme.of(context).colorScheme;

    final result = TeamAnalyzer.analyze(
      members: members,
      resolvePokemon: dex.byId,
      resolveMove: dex.moveBySlug,
      resolveNature: dex.natureBySlug,
      candidates: dex.allPokemon
          .where((p) => !p.isLegendary && !p.isMythical && p.baseStatTotal >= 400)
          .toList(),
    );

    if (result.size == 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Hãy thêm ít nhất 1 Pokémon để xem phân tích đội hình.'),
        ),
      );
    }

    final activeDef = result.defensive
        .where((d) => d.weak > 0 || d.resist > 0 || d.immune > 0)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Cảnh báo & Điểm cần chú ý
        if (result.warnings.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFF59E0B),
                        size: 20,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Nhận xét & Cảnh báo cân bằng',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...result.warnings.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• '),
                          Expanded(
                            child: Text(w, style: const TextStyle(fontSize: 12.5)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),

        // Balance summary
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cân bằng vai trò',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _BalancePill('Physical', '${result.physicalCount}', cs.primary),
                    const SizedBox(width: 8),
                    _BalancePill('Special', '${result.specialCount}', const Color(0xFFEC4899)),
                    const SizedBox(width: 8),
                    _BalancePill('Mixed', '${result.mixedCount}', const Color(0xFFF59E0B)),
                    const SizedBox(width: 8),
                    _BalancePill('Fast ≥100', '${result.fastCount}', const Color(0xFF10B981)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Stat distribution chart (fl_chart)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Phân bố chỉ số trung bình',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 185,
                  child: BarChart(
                    BarChartData(
                      maxY: 220,
                      gridData: FlGridData(
                        show: true,
                        horizontalInterval: 55,
                        getDrawingHorizontalLine: (v) => FlLine(
                          color: cs.onSurface.withValues(alpha: 0.08),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            getTitlesWidget: (val, meta) => Text(
                              val.toInt().toString(),
                              style: TextStyle(
                                fontSize: 10,
                                color: cs.onSurface.withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, meta) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= AppConstants.statKeys.length) {
                                return const SizedBox.shrink();
                              }
                              final key = AppConstants.statKeys[idx];
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  AppConstants.statShort[key]!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(
                        AppConstants.statKeys.length,
                        (idx) {
                          final key = AppConstants.statKeys[idx];
                          final val = result.statAvg[key] ?? 0;
                          return BarChartGroupData(
                            x: idx,
                            barRods: [
                              BarChartRodData(
                                toY: val.clamp(0, 220),
                                width: 22,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                                color: AppConstants.statColor(val.round()),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Type Coverage tấn công
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bao phủ tấn công (${result.coveredTypes.length}/18 hệ)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: result.coveredTypes
                      .map((t) => TypeBadge(type: t, compact: true))
                      .toList(),
                ),
                if (result.uncoveredTypes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Chưa đánh siêu hiệu quả (${result.uncoveredTypes.length}):',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: result.uncoveredTypes
                        .map((t) => Opacity(
                              opacity: 0.55,
                              child: TypeBadge(type: t, compact: true),
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Defensive coverage table
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thống kê phòng thủ theo hệ',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Expanded(
                      flex: 3,
                      child: Text(
                        'Hệ',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Expanded(
                      flex: 2,
                      child: Text(
                        'Yếu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ),
                    const Expanded(
                      flex: 2,
                      child: Text(
                        'Kháng',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ),
                    const Expanded(
                      flex: 2,
                      child: Text(
                        'Miễn',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF60A5FA),
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(),
                ...activeDef.map((d) {
                  final isProblem = result.problemTypes.contains(d.type);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 5),
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isProblem
                          ? const Color(0xFFEF4444).withValues(alpha: 0.1)
                          : null,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: TypeBadge(type: d.type, compact: true),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            d.weak > 0 ? '${d.weak}' : '—',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: d.weak >= 2
                                  ? const Color(0xFFEF4444)
                                  : null,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            d.resist > 0 ? '${d.resist}' : '—',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: d.resist > 0
                                  ? const Color(0xFF10B981)
                                  : null,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            d.immune > 0 ? '${d.immune}' : '—',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: d.immune > 0
                                  ? const Color(0xFF60A5FA)
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),

        // Gợi ý Pokémon bổ sung
        if (result.suggestions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Gợi ý Pokémon bổ sung',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...result.suggestions.map(
                    (s) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: PokemonSprite(
                        url: s.pokemon.effectiveSprite,
                        size: 46,
                      ),
                      title: Row(
                        children: [
                          Text(
                            s.pokemon.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 6),
                          ...s.pokemon.types.map(
                            (t) => Padding(
                              padding: const EdgeInsets.only(right: 3),
                              child: TypeBadge(type: t, compact: true),
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        s.reasons.join(' · '),
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: onAddSuggested != null && members.length < 6
                          ? IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => onAddSuggested!(s.pokemon.id),
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _BalancePill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _BalancePill(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
