import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../models/team_model.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../services/showdown_codec.dart';
import '../../services/stat_calculator.dart';
import '../../widgets/pokemon_sprite.dart';
import '../../widgets/skill_widgets.dart';
import '../../widgets/type_badge.dart';
import '../pokedex/pokemon_detail_screen.dart';
import '../team_builder/team_analysis_view.dart';
import '../team_builder/team_editor_screen.dart';

class FeaturedTeamDetailScreen extends StatelessWidget {
  final FeaturedTeamModel team;

  const FeaturedTeamDetailScreen({super.key, required this.team});

  @override
  Widget build(BuildContext context) {
    final dex = context.watch<PokedexProvider>();
    final teamProv = context.read<TeamProvider>();
    final cs = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(team.title, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: 'Sao chép Showdown Paste',
              icon: const Icon(Icons.content_copy_rounded),
              onPressed: () {
                final paste = ShowdownCodec.exportTeam(
                  members: team.members,
                  resolvePokemon: dex.byId,
                );
                Clipboard.setData(ClipboardData(text: paste));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã sao chép Showdown Paste!'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: '6 Pokémon'),
              Tab(text: 'Phân tích'),
              Tab(text: 'Showdown'),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: ElevatedButton.icon(
              onPressed: () async {
                final cloned = await teamProv.cloneFeaturedTeam(team);
                if (!context.mounted) return;
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => TeamEditorScreen(teamId: cloned.id),
                  ),
                );
              },
              icon: const Icon(Icons.copy_all_rounded),
              label: const Text('Clone về Team Builder để chỉnh sửa'),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Breakdown 6 slot
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Chip(
                              label: Text(team.eventTag),
                              visualDensity: VisualDensity.compact,
                            ),
                            Chip(
                              label: Text(team.format),
                              visualDensity: VisualDensity.compact,
                            ),
                            if (team.winRate > 0)
                              Chip(
                                label: Text(
                                  '${team.winRate.toStringAsFixed(1)}% WR',
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        if (team.summary.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            team.summary,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: team.rentalCode),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Đã copy: ${team.rentalCode}'),
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              Icon(Icons.qr_code_2, color: cs.primary),
                              const SizedBox(width: 8),
                              Text(
                                'Rental Code: ${team.rentalCode}',
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Spacer(),
                              const Icon(Icons.copy, size: 16),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...team.members.map((m) {
                  final p = dex.byId(m.pokemonId);
                  if (p == null) return const SizedBox.shrink();
                  final nature = dex.natureBySlug(m.nature);
                  final calc = StatCalculator.calculateStats(
                    baseStats: p.baseStats,
                    level: m.level,
                    evs: m.evs,
                    ivs: m.ivs,
                    nature: nature,
                  );
                  final evSummary = AppConstants.statKeys
                      .where((k) => (m.evs[k] ?? 0) > 0)
                      .map((k) => '${m.evs[k]} ${AppConstants.statShort[k]}')
                      .join(' / ');

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PokemonDetailScreen(pokemon: p),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                PokemonSprite(url: p.effectiveArtwork, size: 64),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.displayName,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 4,
                                        runSpacing: 4,
                                        children: [
                                          ...p.types.map(
                                            (t) => TypeBadge(
                                              type: t,
                                              compact: true,
                                            ),
                                          ),
                                          if (m.teraType != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2.5,
                                              ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: AppConstants.typeColor(
                                                    m.teraType!,
                                                  ),
                                                ),
                                              ),
                                              child: Text(
                                                'Tera ${AppConstants.titleCase(m.teraType!)}',
                                                style: const TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        '${m.item != null ? AppConstants.titleCase(m.item!) : 'No Item'} · ${m.ability != null ? AppConstants.titleCase(m.ability!) : '—'} · ${AppConstants.titleCase(m.nature)}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: cs.onSurface
                                              .withValues(alpha: 0.72),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: m.moves.map((mvSlug) {
                                final mv = dex.moveBySlug(mvSlug);
                                final color = AppConstants.typeColor(
                                  mv?.type ?? 'normal',
                                );
                                return InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => showMoveDetailSheet(
                                    context,
                                    slug: mvSlug,
                                    move: mv,
                                    pokemonTypes: p.types,
                                    teraType: m.teraType,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: color.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Text(
                                      AppConstants.titleCase(mvSlug),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'EVs: ${evSummary.isEmpty ? '0' : evSummary}',
                              style: TextStyle(
                                fontSize: 11,
                                color: cs.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Lv.${m.level} Stats: '
                              'HP ${calc['hp']} · Atk ${calc['attack']} · '
                              'Def ${calc['defense']} · SpA ${calc['special_attack']} · '
                              'SpD ${calc['special_defense']} · Spe ${calc['speed']}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),

            // Tab 2: Analysis live
            TeamAnalysisView(members: team.members),

            // Tab 3: Showdown Paste
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      ShowdownCodec.exportTeam(
                        members: team.members,
                        resolvePokemon: dex.byId,
                      ),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
