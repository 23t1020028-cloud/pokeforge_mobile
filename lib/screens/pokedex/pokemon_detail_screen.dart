import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/database_models.dart';
import '../../models/pokemon_model.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../services/type_calculator.dart';
import '../../widgets/pokemon_sprite.dart';
import '../../widgets/skill_widgets.dart';
import '../../widgets/stat_bar.dart';
import '../../widgets/type_badge.dart';
import '../team_builder/team_editor_screen.dart';

enum _MoveSortMode { learnOrder, powerDesc, nameAsc }

class PokemonDetailScreen extends StatefulWidget {
  final PokemonModel pokemon;

  const PokemonDetailScreen({super.key, required this.pokemon});

  @override
  State<PokemonDetailScreen> createState() => _PokemonDetailScreenState();
}

class _PokemonDetailScreenState extends State<PokemonDetailScreen> {
  final TextEditingController _moveSearchCtrl = TextEditingController();
  String _moveQuery = '';
  String? _selectedCategory; // physical | special | status
  String? _selectedMethod; // level-up | machine | other
  bool _onlyStab = false;
  bool _showAllMoves = false;
  _MoveSortMode _sortMode = _MoveSortMode.learnOrder;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PokedexProvider>().ensureMovesForPokemon(widget.pokemon);
    });
  }

  @override
  void dispose() {
    _moveSearchCtrl.dispose();
    super.dispose();
  }

  void _resetMoveFilters() {
    setState(() {
      _moveSearchCtrl.clear();
      _moveQuery = '';
      _selectedCategory = null;
      _selectedMethod = null;
      _onlyStab = false;
      _sortMode = _MoveSortMode.learnOrder;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dex = context.watch<PokedexProvider>();
    final teamProv = context.read<TeamProvider>();
    final pokemon = dex.byId(widget.pokemon.id) ?? widget.pokemon;
    final isFav = dex.isFavorite(pokemon.id);
    final isLoadingMoves = dex.isLoadingMovesFor(pokemon.id);
    final cs = Theme.of(context).colorScheme;
    final primaryType =
        pokemon.types.isNotEmpty ? pokemon.types.first : 'normal';
    final tint = AppConstants.typeColor(primaryType);
    final matchups = TypeCalculator.classify(
      TypeCalculator.defensiveProfile(pokemon.types),
    );

    // Chuẩn bị dữ liệu danh sách kỹ năng (Moveset)
    final entryBySlug = <String, PokemonMoveEntry>{
      for (final e in pokemon.moveEntries) e.slug: e,
    };
    final allSlugs = pokemon.learnableMoves;
    var stabCount = 0;
    for (final s in allSlugs) {
      final mv = dex.moveBySlug(s);
      if (mv != null && mv.isStabFor(pokemon.types)) {
        stabCount++;
      }
    }

    final filteredMoves = <({String slug, MoveModel? move, PokemonMoveEntry? entry})>[];
    final q = _moveQuery.trim().toLowerCase();
    for (final slug in allSlugs) {
      final mv = dex.moveBySlug(slug);
      final entry = entryBySlug[AppConstants.slugify(slug)];

      if (_selectedMethod != null) {
        final method = entry?.learnMethod ?? 'other';
        if (_selectedMethod == 'tutor-egg') {
          if (method != 'tutor' && method != 'egg') continue;
        } else if (method != _selectedMethod) {
          continue;
        }
      }
      if (_selectedCategory != null) {
        if (mv == null || mv.category.toLowerCase() != _selectedCategory) {
          continue;
        }
      }
      if (_onlyStab) {
        if (mv == null || !mv.isStabFor(pokemon.types)) continue;
      }
      if (q.isNotEmpty) {
        final name = (mv?.displayName ?? AppConstants.titleCase(slug)).toLowerCase();
        final desc = (mv?.description ?? '').toLowerCase();
        final type = (mv?.type ?? '').toLowerCase();
        if (!name.contains(q) && !desc.contains(q) && !type.contains(q)) {
          continue;
        }
      }
      filteredMoves.add((slug: slug, move: mv, entry: entry));
    }

    switch (_sortMode) {
      case _MoveSortMode.learnOrder:
        break;
      case _MoveSortMode.powerDesc:
        filteredMoves.sort((a, b) {
          final pA = a.move?.effectivePowerFor(pokemon.types) ?? -1;
          final pB = b.move?.effectivePowerFor(pokemon.types) ?? -1;
          return pB.compareTo(pA);
        });
        break;
      case _MoveSortMode.nameAsc:
        filteredMoves.sort((a, b) => a.slug.compareTo(b.slug));
        break;
    }

    final visibleMoves = _showAllMoves
        ? filteredMoves
        : filteredMoves.take(12).toList();

    final hasActiveMoveFilter = _moveQuery.isNotEmpty ||
        _selectedCategory != null ||
        _selectedMethod != null ||
        _onlyStab;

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
              final suggested = dex.suggestMovesFor(pokemon);
              final err = await teamProv.addPokemonToTeam(
                teamId: target.id,
                pokemon: pokemon,
                initialMoves: suggested,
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
                colors: [
                  tint.withValues(alpha: 0.3),
                  tint.withValues(alpha: 0.05),
                ],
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
                  children:
                      pokemon.types.map((t) => TypeBadge(type: t)).toList(),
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
                    _MatchupRow(
                      label: 'Yếu ×4',
                      types: matchups.doubleWeaknesses,
                    ),
                  if (matchups.weaknesses.isNotEmpty)
                    _MatchupRow(label: 'Yếu ×2', types: matchups.weaknesses),
                  if (matchups.resistances.isNotEmpty)
                    _MatchupRow(
                      label: 'Kháng ×0.5',
                      types: matchups.resistances,
                    ),
                  if (matchups.doubleResistances.isNotEmpty)
                    _MatchupRow(
                      label: 'Kháng ×0.25',
                      types: matchups.doubleResistances,
                    ),
                  if (matchups.immunities.isNotEmpty)
                    _MatchupRow(
                      label: 'Miễn nhiễm ×0',
                      types: matchups.immunities,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // KỸ NĂNG ĐẶC TÍNH (ABILITIES)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 20,
                        color: cs.primary,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Kỹ năng Đặc tính (Abilities)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${pokemon.abilities.length}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: cs.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (pokemon.abilities.isEmpty)
                    Text(
                      'Chưa có dữ liệu đặc tính cho Pokémon này.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurface.withValues(alpha: 0.65),
                      ),
                    )
                  else
                    ...pokemon.abilities.map((ab) {
                      final info = dex.abilityBySlug(ab.name);
                      return SkillAbilityCard(
                        slot: ab,
                        info: info,
                        onTap: () => showAbilityDetailSheet(
                          context,
                          abilitySlug: ab.name,
                          isHidden: ab.isHidden,
                          info: info,
                          owners: dex.pokemonWithAbility(ab.name),
                          onTapPokemon: (other) {
                            if (other.id == pokemon.id) return;
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    PokemonDetailScreen(pokemon: other),
                              ),
                            );
                          },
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
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: _EvoTree(
                        node: pokemon.evolution!,
                        currentId: pokemon.id,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // BỘ KỸ NĂNG CHIẾN ĐẤU (LEARNABLE MOVES)
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.bolt_rounded, size: 22, color: tint),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Bộ kỹ năng chiến đấu',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (isLoadingMoves)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      if (stabCount > 0)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.emerald(context)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$stabCount STAB',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.emerald(context),
                              ),
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${allSlugs.length} chiêu',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: cs.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (allSlugs.isEmpty && isLoadingMoves)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Column(
                          children: [
                            const CircularProgressIndicator(),
                            const SizedBox(height: 10),
                            Text(
                              'Đang tải bộ kỹ năng của ${pokemon.displayName}...',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: cs.onSurface.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (allSlugs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Column(
                          children: [
                            Text(
                              'Chưa tải được danh sách kỹ năng học được.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: cs.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  dex.ensureMovesForPokemon(pokemon),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Tải bộ kỹ năng'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    // Thanh tìm kiếm kỹ năng
                    TextField(
                      controller: _moveSearchCtrl,
                      decoration: InputDecoration(
                        hintText:
                            'Tìm kỹ năng của ${pokemon.displayName} (tên, hệ, hiệu ứng)...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                        suffixIcon: _moveQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () => setState(() {
                                  _moveSearchCtrl.clear();
                                  _moveQuery = '';
                                }),
                              )
                            : null,
                      ),
                      onChanged: (v) => setState(() => _moveQuery = v),
                    ),
                    const SizedBox(height: 10),

                    // Phương thức học (nếu có dữ liệu moveEntries)
                    if (pokemon.moveEntries.isNotEmpty) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final item in const [
                              (key: null, label: 'Tất cả nguồn'),
                              (key: 'level-up', label: 'Lên cấp (Lv)'),
                              (key: 'machine', label: 'TM / Máy'),
                              (key: 'tutor-egg', label: 'Tutor & Egg'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(item.label),
                                  selected: _selectedMethod == item.key,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) => setState(
                                    () => _selectedMethod = item.key,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Bộ lọc STAB + Category + Sắp xếp
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('STAB ×1.5'),
                            selected: _onlyStab,
                            visualDensity: VisualDensity.compact,
                            selectedColor: const Color(0xFF10B981)
                                .withValues(alpha: 0.22),
                            onSelected: (v) => setState(() => _onlyStab = v),
                          ),
                          const SizedBox(width: 6),
                          for (final cat in const [
                            (key: 'physical', label: 'Physical'),
                            (key: 'special', label: 'Special'),
                            (key: 'status', label: 'Status'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(cat.label),
                                selected: _selectedCategory == cat.key,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(
                                  () => _selectedCategory =
                                      _selectedCategory == cat.key
                                          ? null
                                          : cat.key,
                                ),
                              ),
                            ),
                          PopupMenuButton<_MoveSortMode>(
                            tooltip: 'Sắp xếp kỹ năng',
                            onSelected: (m) => setState(() => _sortMode = m),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: _MoveSortMode.learnOrder,
                                child: Text('Theo cấp độ / nguồn học'),
                              ),
                              PopupMenuItem(
                                value: _MoveSortMode.powerDesc,
                                child: Text('Sát thương (Power) giảm dần'),
                              ),
                              PopupMenuItem(
                                value: _MoveSortMode.nameAsc,
                                child: Text('Tên A → Z'),
                              ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Theme.of(context).dividerColor,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.sort_rounded, size: 15),
                                  const SizedBox(width: 4),
                                  Text(
                                    _sortMode == _MoveSortMode.powerDesc
                                        ? 'Power ↓'
                                        : _sortMode == _MoveSortMode.nameAsc
                                            ? 'A → Z'
                                            : 'Theo cấp',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (filteredMoves.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(Icons.filter_alt_off_rounded, size: 34),
                              const SizedBox(height: 6),
                              const Text(
                                'Không có kỹ năng nào khớp bộ lọc hiện tại.',
                                style: TextStyle(fontSize: 12.5),
                              ),
                              if (hasActiveMoveFilter)
                                TextButton(
                                  onPressed: _resetMoveFilters,
                                  child: const Text('Đặt lại bộ lọc kỹ năng'),
                                ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      ...visibleMoves.map(
                        (item) => SkillMoveCard(
                          slug: item.slug,
                          move: item.move,
                          learnEntry: item.entry,
                          pokemonTypes: pokemon.types,
                          onTap: () => showMoveDetailSheet(
                            context,
                            slug: item.slug,
                            move: item.move,
                            learnEntry: item.entry,
                            pokemonTypes: pokemon.types,
                          ),
                        ),
                      ),
                      if (filteredMoves.length > 12)
                        Center(
                          child: TextButton.icon(
                            onPressed: () => setState(
                              () => _showAllMoves = !_showAllMoves,
                            ),
                            icon: Icon(
                              _showAllMoves
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                            ),
                            label: Text(
                              _showAllMoves
                                  ? 'Thu gọn danh sách'
                                  : 'Xem tất cả ${filteredMoves.length} kỹ năng',
                            ),
                          ),
                        ),
                    ],
                  ],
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
