import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/natures.dart';
import '../../models/database_models.dart';
import '../../models/pokemon_model.dart';
import '../../models/team_model.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../services/stat_calculator.dart';
import '../../widgets/pokemon_sprite.dart';
import '../../widgets/type_badge.dart';

/// Màn hình tùy chỉnh chi tiết từng Pokémon trong đội (EV Sliders bước 4,
/// giới hạn 252/stat và 510 tổng, IV 0–31, Nature, Ability, Held Item, 4 Moves).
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

  Future<void> _pickMove(int moveIndex, PokemonModel pokemon) async {
    var query = '';
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final learnable = pokemon.learnableMoves.where((slug) {
            final label = AppConstants.titleCase(slug).toLowerCase();
            return query.isEmpty || label.contains(query.toLowerCase());
          }).toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            builder: (_, ctrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Lọc chiêu thức Pokémon học được...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setModalState(() => query = v),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: ctrl,
                    itemCount: learnable.length,
                    itemBuilder: (_, idx) {
                      final slug = learnable[idx];
                      final mv = context.read<PokedexProvider>().moveBySlug(slug);
                      final alreadyUsed = _draft.moves.contains(slug) &&
                          (moveIndex >= _draft.moves.length ||
                              _draft.moves[moveIndex] != slug);
                      return ListTile(
                        enabled: !alreadyUsed,
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                AppConstants.titleCase(slug),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (mv != null)
                              TypeBadge(type: mv.type, compact: true),
                          ],
                        ),
                        subtitle: mv != null
                            ? Text(
                                '${AppConstants.titleCase(mv.category)} · Power ${mv.power ?? '—'} · Acc ${mv.accuracy ?? '—'}',
                              )
                            : null,
                        onTap: () => Navigator.of(ctx).pop(slug),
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
        final nextMoves = List<String>.from(_draft.moves);
        while (nextMoves.length <= moveIndex) {
          nextMoves.add('');
        }
        nextMoves[moveIndex] = chosen;
        _draft = _draft.copyWith(
          moves: nextMoves.where((e) => e.isNotEmpty).toList(),
        );
      });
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

    return Scaffold(
      appBar: AppBar(
        title: Text(pokemon.displayName),
        actions: [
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

          // Level, Nature, Ability, Item, Tera Type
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
                    onChanged: (v) =>
                        setState(() => _draft = _draft.copyWith(level: v.round())),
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
                  DropdownButtonFormField<String>(
                    initialValue: pokemon.abilities
                            .any((a) => a.name == _draft.ability)
                        ? _draft.ability
                        : (pokemon.abilities.isNotEmpty
                            ? pokemon.abilities.first.name
                            : null),
                    decoration: const InputDecoration(labelText: 'Ability'),
                    items: pokemon.abilities
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.name,
                            child: Text(
                              '${a.displayName}${a.isHidden ? ' (Hidden)' : ''}',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _draft = _draft.copyWith(ability: v)),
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

          // Moves (4 slots)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chiêu thức (tối đa 4)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.5,
                    ),
                    itemCount: 4,
                    itemBuilder: (_, idx) {
                      final slug =
                          idx < _draft.moves.length ? _draft.moves[idx] : null;
                      final mv = slug != null ? dex.moveBySlug(slug) : null;
                      final color = mv != null
                          ? AppConstants.typeColor(mv.type)
                          : cs.outline;
                      return InkWell(
                        onTap: () => _pickMove(idx, pokemon),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: mv != null
                                ? color.withValues(alpha: 0.16)
                                : cs.onSurface.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: color.withValues(alpha: mv != null ? 0.5 : 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                slug != null
                                    ? AppConstants.titleCase(slug)
                                    : '+ Move ${idx + 1}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                              if (mv != null)
                                Text(
                                  '${AppConstants.titleCase(mv.type)} · ${mv.power ?? '—'} Pow',
                                  style: const TextStyle(fontSize: 10),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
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
                          ? const Color(0xFF10B981)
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
                                        ? const Color(0xFF10B981)
                                        : mod == 90
                                            ? const Color(0xFFEF4444)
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
                                    final map = Map<String, int>.from(_draft.ivs);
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
                                icon: const Icon(Icons.remove_circle_outline, size: 18),
                                onPressed: ev >= 4 ? () => _setEv(stat, ev - 4) : null,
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
                                icon: const Icon(Icons.add_circle_outline, size: 18),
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
