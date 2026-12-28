import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../data/seed_data.dart';
import '../../models/pokemon_model.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../services/type_calculator.dart';
import '../../widgets/pokemon_sprite.dart';
import '../../widgets/stat_bar.dart';
import '../../widgets/type_badge.dart';
import '../team_builder/team_editor_screen.dart';

class PokemonDetailScreen extends StatelessWidget {
  final PokemonModel pokemon;

  const PokemonDetailScreen({super.key, required this.pokemon});

  @override
  Widget build(BuildContext context) {
    final dex = context.watch<PokedexProvider>();
    final teamProv = context.read<TeamProvider>();
    final isFav = dex.isFavorite(pokemon.id);
    final cs = Theme.of(context).colorScheme;
    final primaryType =
        pokemon.types.isNotEmpty ? pokemon.types.first : 'normal';
    final tint = AppConstants.typeColor(primaryType);
    final matchups = TypeCalculator.classify(
      TypeCalculator.defensiveProfile(pokemon.types),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('${pokemon.displayName} ${pokemon.dexLabel}'),
        actions: [
          IconButton(
            icon: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? const Color(0xFFFF5A5F) : null,
            ),
            onPressed: () => dex.toggleFavorite(pokemon.id),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton.icon(
            onPressed: () async {
              var target = teamProv.defaultTeam;
              target ??= await teamProv.createTeam(name: 'Đội của tôi');
              final err = await teamProv.addPokemonToTeam(
                teamId: target.id,
                pokemon: pokemon,
              );
              if (!context.mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(err)));
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TeamEditorScreen(teamId: target!.id),
                  ),
                );
              }
            },
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Thêm vào Team Builder'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Artwork header
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [tint.withValues(alpha: 0.3), tint.withValues(alpha: 0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tint.withValues(alpha: 0.35)),
            ),
            child: Column(
              children: [
                PokemonSprite(url: pokemon.effectiveArtwork, size: 160),
                const SizedBox(height: 8),
                Text(
                  pokemon.displayName,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (pokemon.genus.isNotEmpty)
                  Text(
                    '${pokemon.genus} · ${pokemon.generationLabel}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: pokemon.types.map((t) => TypeBadge(type: t)).toList(),
                ),
                if (pokemon.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    pokemon.description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _InfoPill(
                      label: 'Chiều cao',
                      value: '${pokemon.heightMeters.toStringAsFixed(1)} m',
                    ),
                    _InfoPill(
                      label: 'Cân nặng',
                      value: '${pokemon.weightKg.toStringAsFixed(1)} kg',
                    ),
                    _InfoPill(
                      label: 'Tổng BST',
                      value: '${pokemon.baseStatTotal}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Base stats
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Base Stats',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  for (final k in AppConstants.statKeys)
                    StatBar(
                      label: AppConstants.statLabels[k]!,
                      value: pokemon.baseStats[k] ?? 0,
                      maxValue: 180,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Type matchups
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tương khắc phòng thủ (tự động tính)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  if (matchups.doubleWeaknesses.isNotEmpty)
                    _MatchupRow(label: 'Yếu ×4', types: matchups.doubleWeaknesses),
                  if (matchups.weaknesses.isNotEmpty)
                    _MatchupRow(label: 'Yếu ×2', types: matchups.weaknesses),
                  if (matchups.resistances.isNotEmpty)
                    _MatchupRow(label: 'Kháng ×0.5', types: matchups.resistances),
                  if (matchups.doubleResistances.isNotEmpty)
                    _MatchupRow(
                      label: 'Kháng ×0.25',
                      types: matchups.doubleResistances,
                    ),
                  if (matchups.immunities.isNotEmpty)
                    _MatchupRow(label: 'Miễn nhiễm ×0', types: matchups.immunities),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Abilities
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Abilities',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...pokemon.abilities.map((ab) {
                    final info = SeedData.findAbility(ab.name);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: ab.isHidden
                                  ? const Color(0xFFF59E0B).withValues(alpha: 0.2)
                                  : cs.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              ab.isHidden ? 'Hidden' : 'Normal',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: ab.isHidden
                                    ? const Color(0xFFF59E0B)
                                    : cs.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ab.displayName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (info != null)
                                  Text(
                                    info.description,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurface.withValues(alpha: 0.7),
                                    ),
                                  ),
                              ],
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

          // Evolution chain
          if (pokemon.evolution != null) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Chuỗi tiến hóa',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: _EvoTree(node: pokemon.evolution!, currentId: pokemon.id),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Learnable moves
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chiêu thức nổi bật (${pokemon.learnableMoves.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...pokemon.learnableMoves.take(12).map((slug) {
                    final mv = SeedData.findMove(slug);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        AppConstants.titleCase(slug),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: mv != null
                          ? Text(
                              '${AppConstants.titleCase(mv.category)} · Power ${mv.power ?? '—'} · Acc ${mv.accuracy ?? '—'} · PP ${mv.pp}',
                              style: const TextStyle(fontSize: 11.5),
                            )
                          : null,
                      trailing: mv != null
                          ? TypeBadge(type: mv.type, compact: true)
                          : null,
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final String value;
  const _InfoPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

class _MatchupRow extends StatelessWidget {
  final String label;
  final List<String> types;
  const _MatchupRow({required this.label, required this.types});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children:
                  types.map((t) => TypeBadge(type: t, compact: true)).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _EvoTree extends StatelessWidget {
  final EvolutionNode node;
  final int currentId;
  const _EvoTree({required this.node, required this.currentId});

  @override
  Widget build(BuildContext context) {
    final isCurrent = node.id == currentId;
    return Row(
      children: [
        if (node.condition.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              children: [
                const Icon(Icons.arrow_forward_rounded, size: 18),
                Text(
                  node.condition,
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isCurrent
                  ? Theme.of(context).colorScheme.primary
                  : Colors.transparent,
              width: 2,
            ),
            color: isCurrent
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
                : null,
          ),
          child: Column(
            children: [
              PokemonSprite(url: node.spriteUrl, size: 54),
              Text(
                node.displayName,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (node.children.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: node.children
                .map((c) => _EvoTree(node: c, currentId: currentId))
                .toList(),
          ),
      ],
    );
  }
}
