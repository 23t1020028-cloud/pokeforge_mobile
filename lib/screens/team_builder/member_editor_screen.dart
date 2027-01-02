import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/natures.dart';
import '../../core/theme.dart';
import '../../core/type_matrix.dart';
import '../../models/database_models.dart';
import '../../models/pokemon_model.dart';
import '../../models/team_model.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../services/stat_calculator.dart';
import '../../widgets/pokemon_sprite.dart';
import '../../widgets/skill_widgets.dart';
import '../../widgets/type_badge.dart';
import '../pokedex/pokemon_detail_screen.dart';

/// Màn hình tùy chỉnh chi tiết từng Pokémon trong đội (EV Sliders bước 4,
/// giới hạn 252/stat và 510 tổng, IV 0–31, Nature, Ability, Held Item, 4 Kỹ năng).
class MemberEditorScreen extends StatefulWidget {
  final String teamId;
  final String slotId;

  const MemberEditorScreen({
    super.key,
    required this.teamId,
    required this.slotId,
  });

  @override
  State<MemberEditorScreen> createState() => _MemberEditorScreenState();
}

class _MemberEditorScreenState extends State<MemberEditorScreen> {
  late TeamPokemonModel _draft;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      final team = context.read<TeamProvider>().byId(widget.teamId);
      final member =
          team?.members.where((m) => m.slotId == widget.slotId).firstOrNull;
      if (member != null) {
        _draft = member.copyWith(
          evs: Map<String, int>.from(member.evs),
          ivs: Map<String, int>.from(member.ivs),
          moves: List<String>.from(member.moves),
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final dex = context.read<PokedexProvider>();
          final p = dex.byId(_draft.pokemonId);
          if (p != null) {
            dex.ensureMovesForPokemon(p);
          }
        });
      }
      _loaded = true;
    }
  }

  Future<void> _save() async {
    await context.read<TeamProvider>().updateMember(widget.teamId, _draft);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã lưu cấu hình Pokémon!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _setEv(String stat, int value) {
    final rounded = ((value ~/ AppConstants.evStep) * AppConstants.evStep)
        .clamp(0, AppConstants.maxEvPerStat);
    final maxAllowed = StatCalculator.maxAllowedEvForStat(_draft.evs, stat);
    final applied = rounded > maxAllowed ? maxAllowed : rounded;
    setState(() {
      final nextEvs = Map<String, int>.from(_draft.evs);
      nextEvs[stat] = applied;
      _draft = _draft.copyWith(evs: nextEvs);
    });
  }

  void _applyMoveAt(int moveIndex, String chosenSlug) {
    setState(() {
      final nextMoves = List<String>.from(_draft.moves);
      if (moveIndex < nextMoves.length) {
        nextMoves[moveIndex] = chosenSlug;
      } else {
        nextMoves.add(chosenSlug);
      }
      final deduped = <String>[];
      for (final m in nextMoves) {
        if (m.isNotEmpty && !deduped.contains(m)) deduped.add(m);
      }
      _draft = _draft.copyWith(moves: deduped.take(4).toList());
    });
  }

  void _removeMoveAt(int moveIndex) {
    if (moveIndex >= _draft.moves.length) return;
    setState(() {
      final next = List<String>.from(_draft.moves)..removeAt(moveIndex);
      _draft = _draft.copyWith(moves: next);
    });
  }

  Future<void> _autoSuggestMoves(PokemonModel pokemon) async {
    final dex = context.read<PokedexProvider>();
    final updated = await dex.ensureMovesForPokemon(pokemon);
    if (!mounted) return;
    final suggested = dex.suggestMovesFor(updated);
    if (suggested.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa có dữ liệu kỹ năng để gợi ý.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() {
      _draft = _draft.copyWith(moves: suggested);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã gợi ý ${suggested.length} kỹ năng tối ưu cho ${updated.displayName}!',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickMove(int moveIndex, PokemonModel initialPokemon) async {
    final dexRead = context.read<PokedexProvider>();
    dexRead.ensureMovesForPokemon(initialPokemon);

    var query = '';
    String? filterCategory;
    String? filterType;
    var onlyStab = false;
    var showAllServerMoves = false;

    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final dex = ctx.watch<PokedexProvider>();
          final pokemon = dex.byId(initialPokemon.id) ?? initialPokemon;
          final isLoading = dex.isLoadingMovesFor(pokemon.id);
          final entryBySlug = <String, PokemonMoveEntry>{
            for (final e in pokemon.moveEntries) e.slug: e,
          };

          final useAllMoves =
              showAllServerMoves || (!isLoading && pokemon.learnableMoves.isEmpty);
          final rawSlugs = useAllMoves
              ? dex.moves.map((m) => m.name).toList()
              : pokemon.learnableMoves;

          final q = query.trim().toLowerCase();
          final filtered = <String>[];
          for (final slug in rawSlugs) {
            final mv = dex.moveBySlug(slug);
            if (filterCategory != null &&
                (mv == null || mv.category.toLowerCase() != filterCategory)) {
              continue;
            }
            if (filterType != null &&
                (mv == null || mv.type.toLowerCase() != filterType)) {
              continue;
            }
            if (onlyStab &&
                (mv == null ||
                    !mv.isStabFor(pokemon.types, teraType: _draft.teraType))) {
              continue;
            }
            if (q.isNotEmpty) {
              final label =
                  (mv?.displayName ?? AppConstants.titleCase(slug)).toLowerCase();
              final desc = (mv?.description ?? '').toLowerCase();
              if (!label.contains(q) && !desc.contains(q)) continue;
            }
            filtered.add(slug);
          }

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.84,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            builder: (_, ctrl) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Chọn kỹ năng · Ô ${moveIndex + 1}',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (isLoading)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Tìm tên kỹ năng hoặc hiệu ứng...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          isDense: true,
                          suffixIcon: query.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () =>
                                      setModalState(() => query = ''),
                                )
                              : null,
                        ),
                        onChanged: (v) => setModalState(() => query = v),
                      ),
                      const SizedBox(height: 8),
                      // Chuyển đổi nguồn kỹ năng: Học được vs Toàn bộ kho chiêu
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: Text(
                                'Học được (${pokemon.learnableMoves.length})',
                              ),
                              selected: !useAllMoves,
                              visualDensity: VisualDensity.compact,
                              onSelected: pokemon.learnableMoves.isEmpty
                                  ? null
                                  : (_) => setModalState(
                                        () => showAllServerMoves = false,
                                      ),
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              label: Text('Kho kỹ năng (${dex.moves.length})'),
                              selected: useAllMoves,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) => setModalState(
                                () => showAllServerMoves = true,
                              ),
                            ),
                            const SizedBox(width: 6),
                            FilterChip(
                              label: const Text('STAB'),
                              selected: onlyStab,
                              visualDensity: VisualDensity.compact,
                              selectedColor: const Color(0xFF10B981)
                                  .withValues(alpha: 0.22),
                              onSelected: (v) =>
                                  setModalState(() => onlyStab = v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Lọc theo Category + Hệ
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final cat in const [
                              (key: 'physical', label: 'Physical'),
                              (key: 'special', label: 'Special'),
                              (key: 'status', label: 'Status'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(cat.label),
                                  selected: filterCategory == cat.key,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) => setModalState(
                                    () => filterCategory =
                                        filterCategory == cat.key
                                            ? null
                                            : cat.key,
                                  ),
                                ),
                              ),
                            PopupMenuButton<String?>(
                              tooltip: 'Lọc theo hệ kỹ năng',
                              onSelected: (t) => setModalState(
                                () => filterType = t == '' ? null : t,
                              ),
                              itemBuilder: (_) => [
                                const PopupMenuItem<String?>(
                                  value: '',
                                  child: Text('Tất cả 18 hệ'),
                                ),
                                ...AppConstants.types.map(
                                  (t) => PopupMenuItem<String?>(
                                    value: t,
                                    child: Text(AppConstants.titleCase(t)),
                                  ),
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
                                    color: filterType != null
                                        ? AppConstants.typeColor(filterType!)
                                        : Theme.of(ctx).dividerColor,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.filter_list_rounded,
                                      size: 15,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      filterType != null
                                          ? AppConstants.titleCase(filterType!)
                                          : 'Hệ',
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
                    ],
                  ),
                ),
                Expanded(
                  child: isLoading && filtered.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : filtered.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  'Không tìm thấy kỹ năng phù hợp.',
                                  style: TextStyle(
                                    color: Theme.of(ctx)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: ctrl,
                              padding:
                                  const EdgeInsets.fromLTRB(16, 4, 16, 20),
                              itemCount: filtered.length,
                              itemBuilder: (_, idx) {
                                final slug = filtered[idx];
                                final mv = dex.moveBySlug(slug);
                                final entry =
                                    entryBySlug[AppConstants.slugify(slug)];
                                final currentInThisSlot =
                                    moveIndex < _draft.moves.length &&
                                        _draft.moves[moveIndex] == slug;
                                final alreadyUsedElsewhere =
                                    _draft.moves.contains(slug) &&
                                        !currentInThisSlot;

                                return SkillMoveCard(
                                  slug: slug,
                                  move: mv,
                                  learnEntry: entry,
                                  pokemonTypes: pokemon.types,
                                  teraType: _draft.teraType,
                                  selected: currentInThisSlot,
                                  disabled: alreadyUsedElsewhere,
                                  onTap: () => Navigator.of(sheetCtx).pop(slug),
                                  onInfoTap: () => showMoveDetailSheet(
                                    ctx,
                                    slug: slug,
                                    move: mv,
                                    learnEntry: entry,
                                    pokemonTypes: pokemon.types,
                                    teraType: _draft.teraType,
                                    actionLabel: alreadyUsedElsewhere
                                        ? null
                                        : 'Trang bị vào Ô ${moveIndex + 1}',
                                    onAction: alreadyUsedElsewhere
                                        ? null
                                        : () =>
                                            Navigator.of(sheetCtx).pop(slug),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (chosen != null) {
      _applyMoveAt(moveIndex, chosen);
    }
  }

  Future<void> _pickItem() async {
    var query = '';
    final chosen = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final items = context.read<PokedexProvider>().items
              .where((i) =>
                  query.isEmpty ||
                  i.displayName.toLowerCase().contains(query.toLowerCase()))
              .toList();
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            builder: (_, ctrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Tìm Held Item...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setModalState(() => query = v),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.block),
                  title: const Text('Không cầm vật phẩm'),
                  onTap: () => Navigator.of(ctx).pop(''),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: ctrl,
                    itemCount: items.length,
                    itemBuilder: (_, idx) {
                      final it = items[idx];
                      return ListTile(
                        leading: Image.network(
                          it.spriteUrl,
                          width: 30,
                          height: 30,
                          errorBuilder: (c, e, s) =>
                              const Icon(Icons.inventory_2),
                        ),
                        title: Text(
                          it.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          it.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => Navigator.of(ctx).pop(it.name),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (chosen != null) {
      setState(() {
        _draft = chosen.isEmpty
            ? _draft.copyWith(clearItem: true)
            : _draft.copyWith(item: chosen);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dex = context.watch<PokedexProvider>();
    final team = context.watch<TeamProvider>().byId(widget.teamId);
    final ruleset = Ruleset.byKey(team?.ruleset ?? 'level_50');
    final pokemon = dex.byId(_draft.pokemonId);
    final cs = Theme.of(context).colorScheme;

    if (pokemon == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cấu hình Pokémon')),
        body: const Center(child: Text('Không tìm thấy dữ liệu Pokémon.')),
      );
    }

    final NatureModel? currentNature = dex.natureBySlug(_draft.nature);
    final stats = StatCalculator.calculateStats(
      baseStats: pokemon.baseStats,
      level: _draft.level,
      evs: _draft.evs,
      ivs: _draft.ivs,
      nature: currentNature,
    );
    final remainingEv = AppConstants.maxEvTotal - _draft.evTotal;

    final selectedAbilitySlug =
        pokemon.abilities.any((a) => a.name == _draft.ability)
            ? _draft.ability
            : (pokemon.abilities.isNotEmpty
                ? pokemon.abilities.first.name
                : null);

    // Tính nhanh độ phủ hệ từ 4 kỹ năng đã chọn của Pokémon này
    final activeMoveTypes = _draft.moves
        .map(dex.moveBySlug)
        .whereType<MoveModel>()
        .where((m) =>
            AppConstants.damagingCategories.contains(m.category.toLowerCase()))
        .map((m) => m.type)
        .toSet();
    final superEffectiveTargets = AppConstants.types
        .where((def) => activeMoveTypes.any((atk) => TypeMatrix.get(atk, def) > 1.0))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(pokemon.displayName),
        actions: [
          IconButton(
            tooltip: 'Xem Pokédex & toàn bộ kỹ năng',
            icon: const Icon(Icons.menu_book_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PokemonDetailScreen(pokemon: pokemon),
                ),
              );
            },
          ),
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Lưu'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  PokemonSprite(url: pokemon.effectiveArtwork, size: 78),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${pokemon.displayName} ${pokemon.dexLabel}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          children: pokemon.types
                              .map((t) => TypeBadge(type: t, compact: true))
                              .toList(),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'BST ${pokemon.baseStatTotal} · ${currentNature?.effectLabel ?? 'Trung tính'}',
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
            ),
          ),
          const SizedBox(height: 12),

          // Level, Nature, Item, Tera Type
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Cấp độ (Level)',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Lv. ${_draft.level} / ${ruleset.maxLevel}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  Slider(
                    value: _draft.level.clamp(1, ruleset.maxLevel).toDouble(),
                    min: 1,
                    max: ruleset.maxLevel.toDouble(),
                    divisions: ruleset.maxLevel > 1 ? ruleset.maxLevel - 1 : 1,
                    onChanged: (v) => setState(
                      () => _draft = _draft.copyWith(level: v.round()),
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _draft.nature,
                    decoration: const InputDecoration(labelText: 'Nature'),
                    items: NaturesData.all
                        .map(
                          (n) => DropdownMenuItem(
                            value: n.name,
                            child: Text('${n.displayName} (${n.effectLabel})'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _draft = _draft.copyWith(nature: v));
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _draft.teraType ??
                              (pokemon.types.isNotEmpty
                                  ? pokemon.types.first
                                  : 'normal'),
                          decoration:
                              const InputDecoration(labelText: 'Tera Type'),
                          items: AppConstants.types
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(AppConstants.titleCase(t)),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(
                                () => _draft = _draft.copyWith(teraType: v),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickItem,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 10,
                            ),
                          ),
                          icon: const Icon(Icons.inventory_2_outlined, size: 18),
                          label: Text(
                            _draft.item != null
                                ? AppConstants.titleCase(_draft.item!)
                                : 'Chọn Item',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // KỸ NĂNG ĐẶC TÍNH (ABILITY PICKER KÈM MÔ TẢ TRỰC TIẾP)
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
                        size: 19,
                        color: cs.primary,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Kỹ năng Đặc tính (Ability)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (selectedAbilitySlug != null)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Xem Pokémon khác có cùng đặc tính',
                          icon: const Icon(Icons.info_outline_rounded, size: 19),
                          onPressed: () {
                            final slot = pokemon.abilities.firstWhere(
                              (a) => a.name == selectedAbilitySlug,
                              orElse: () => PokemonAbilitySlot(
                                name: selectedAbilitySlug,
                              ),
                            );
                            showAbilityDetailSheet(
                              context,
                              abilitySlug: slot.name,
                              isHidden: slot.isHidden,
                              info: dex.abilityBySlug(slot.name),
                              owners: dex.pokemonWithAbility(slot.name),
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (pokemon.abilities.isEmpty)
                    Text(
                      'Pokémon này chưa có dữ liệu đặc tính.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurface.withValues(alpha: 0.65),
                      ),
                    )
                  else
                    ...pokemon.abilities.map((ab) {
                      final isSelected = ab.name == selectedAbilitySlug;
                      final info = dex.abilityBySlug(ab.name);
                      return SkillAbilityCard(
                        slot: ab,
                        info: info,
                        isSelected: isSelected,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(ability: ab.name),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // BỘ 4 KỸ NĂNG CHIẾN ĐẤU (4 MOVES)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.bolt_rounded, size: 20, color: cs.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Kỹ năng chiến đấu (${_draft.moves.length}/4)',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: dex.isLoadingMovesFor(pokemon.id)
                            ? null
                            : () => _autoSuggestMoves(pokemon),
                        icon: dex.isLoadingMovesFor(pokemon.id)
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.auto_fix_high_rounded, size: 16),
                        label: const Text('Gợi ý 4 chiêu'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(4, (idx) {
                    final slug =
                        idx < _draft.moves.length ? _draft.moves[idx] : null;
                    final mv = slug != null ? dex.moveBySlug(slug) : null;
                    final color = mv != null
                        ? AppConstants.typeColor(mv.type)
                        : cs.outline;
                    final isStab = mv != null &&
                        mv.isStabFor(
                          pokemon.types,
                          teraType: _draft.teraType,
                        );
                    final isDoubleStab = mv != null &&
                        _draft.teraType != null &&
                        _draft.teraType!.toLowerCase() ==
                            mv.type.toLowerCase() &&
                        pokemon.types.any(
                          (t) => t.toLowerCase() == mv.type.toLowerCase(),
                        );

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: slug != null
                            ? color.withValues(alpha: 0.13)
                            : cs.onSurface.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: color.withValues(
                            alpha: slug != null ? 0.5 : 0.25,
                          ),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _pickMove(idx, pokemon),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: slug == null
                              ? Row(
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: cs.primary.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Text(
                                        '${idx + 1}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: cs.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Chọn kỹ năng số ${idx + 1}...',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: cs.onSurface
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.add_circle_outline_rounded,
                                      size: 20,
                                      color: cs.primary,
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 22,
                                          height: 22,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: color.withValues(alpha: 0.25),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '${idx + 1}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                mv?.displayName ??
                                                    AppConstants.titleCase(slug),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              if (isStab)
                                                StabBadge(
                                                  isDoubleStab: isDoubleStab,
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (mv != null)
                                          TypeBadge(
                                            type: mv.type,
                                            compact: true,
                                          ),
                                        const SizedBox(width: 4),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          onTap: () => showMoveDetailSheet(
                                            context,
                                            slug: slug,
                                            move: mv,
                                            learnEntry:
                                                pokemon.moveEntryFor(slug),
                                            pokemonTypes: pokemon.types,
                                            teraType: _draft.teraType,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Icon(
                                              Icons.info_outline_rounded,
                                              size: 18,
                                              color: cs.onSurface
                                                  .withValues(alpha: 0.65),
                                            ),
                                          ),
                                        ),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          onTap: () => _removeMoveAt(idx),
                                          child: Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Icon(
                                              Icons.close_rounded,
                                              size: 18,
                                              color: cs.onSurface
                                                  .withValues(alpha: 0.65),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (mv != null) ...[
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          MoveCategoryBadge(
                                            category: mv.category,
                                            compact: true,
                                          ),
                                          Text(
                                            'Pow ${mv.power ?? '—'} · Acc ${mv.accuracy != null ? '${mv.accuracy}%' : '—'} · PP ${mv.pp}${mv.priority != 0 ? ' · Pri ${mv.priority > 0 ? '+${mv.priority}' : mv.priority}' : ''}',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: cs.onSurface
                                                  .withValues(alpha: 0.75),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                      ),
                    );
                  }),

                  // Tóm tắt độ phủ tấn công của 4 kỹ năng
                  if (superEffectiveTargets.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cs.onSurface.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Độ phủ sát thương siêu hiệu quả (${superEffectiveTargets.length}/18 hệ):',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: superEffectiveTargets
                                .map((t) => TypeBadge(type: t, compact: true))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Stat Builder – EV Sliders + IV + Live Calculated Stats
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Stat Builder (EV / IV)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _draft = _draft.copyWith(
                              evs: TeamPokemonModel.defaultEvs(),
                            );
                          });
                        },
                        child: const Text('Reset EV'),
                      ),
                    ],
                  ),
                  Text(
                    'Đã dùng: ${_draft.evTotal} / ${AppConstants.maxEvTotal} EV · Còn lại: $remainingEv',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: remainingEv < 4
                          ? AppTheme.emerald(context)
                          : cs.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...AppConstants.statKeys.map((stat) {
                    final base = pokemon.baseStats[stat] ?? 0;
                    final ev = _draft.evs[stat] ?? 0;
                    final iv = _draft.ivs[stat] ?? 31;
                    final finalVal = stats[stat] ?? 0;
                    final mod = StatCalculator.natureModifier(
                      stat,
                      increased: currentNature?.increasedStat,
                      decreased: currentNature?.decreasedStat,
                    );
                    final modLabel = mod == 110
                        ? '+'
                        : mod == 90
                            ? '-'
                            : '';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: 66,
                                child: Text(
                                  '${AppConstants.statShort[stat]}$modLabel',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: mod == 110
                                        ? AppTheme.emerald(context)
                                        : mod == 90
                                            ? AppTheme.danger(context)
                                            : null,
                                  ),
                                ),
                              ),
                              Text(
                                'Base $base',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: cs.onSurface.withValues(alpha: 0.55),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'IV ',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: cs.onSurface.withValues(alpha: 0.65),
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  final nextIv = iv == 31 ? 0 : 31;
                                  setState(() {
                                    final map =
                                        Map<String, int>.from(_draft.ivs);
                                    map[stat] = nextIv;
                                    _draft = _draft.copyWith(ivs: map);
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cs.primary.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    '$iv',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 42,
                                child: Text(
                                  '$finalVal',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  size: 18,
                                ),
                                onPressed: ev >= 4
                                    ? () => _setEv(stat, ev - 4)
                                    : null,
                              ),
                              Expanded(
                                child: Slider(
                                  value: ev.toDouble(),
                                  min: 0,
                                  max: AppConstants.maxEvPerStat.toDouble(),
                                  divisions: AppConstants.maxEvPerStat ~/ 4,
                                  onChanged: (v) => _setEv(stat, v.round()),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  size: 18,
                                ),
                                onPressed: () => _setEv(stat, ev + 4),
                              ),
                              SizedBox(
                                width: 32,
                                child: Text(
                                  '$ev',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                  const Text(
                    'Mẹo: chạm vào ô IV để đổi nhanh giữa 31 và 0 (cho Trick Room / giảm sát thương Foul Play).',
                    style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
