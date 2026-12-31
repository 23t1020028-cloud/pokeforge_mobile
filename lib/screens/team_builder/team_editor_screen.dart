import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../models/pokemon_model.dart';
import '../../models/team_model.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../services/showdown_codec.dart';
import '../../services/stat_calculator.dart';
import '../../widgets/pokemon_sprite.dart';
import '../../widgets/skill_widgets.dart';
import '../../widgets/type_badge.dart';
import 'member_editor_screen.dart';
import 'team_analysis_view.dart';

class TeamEditorScreen extends StatelessWidget {
  final String teamId;

  const TeamEditorScreen({super.key, required this.teamId});

  Future<void> _pickPokemon(
    BuildContext context, {
    int? preferredPosition,
  }) async {
    final dex = context.read<PokedexProvider>();
    final teamProv = context.read<TeamProvider>();
    var query = '';

    final selected = await showModalBottomSheet<PokemonModel>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final list = dex.allPokemon
              .where(
                (p) =>
                    query.isEmpty ||
                    p.displayName.toLowerCase().contains(query.toLowerCase()) ||
                    p.id.toString() == query,
              )
              .toList()
            ..sort((a, b) => a.id.compareTo(b.id));

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Tìm Pokémon để thêm vào đội...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setModalState(() => query = v),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: list.length,
                    itemBuilder: (_, idx) {
                      final p = list[idx];
                      return ListTile(
                        leading: PokemonSprite(url: p.effectiveSprite, size: 44),
                        title: Text(
                          p.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Wrap(
                          spacing: 4,
                          children: p.types
                              .map((t) => TypeBadge(type: t, compact: true))
                              .toList(),
                        ),
                        trailing: Text(
                          'BST ${p.baseStatTotal}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onTap: () => Navigator.of(ctx).pop(p),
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

    if (selected != null && context.mounted) {
      final updated = await dex.ensureMovesForPokemon(selected);
      final suggested = dex.suggestMovesFor(updated);
      final err = await teamProv.addPokemonToTeam(
        teamId: teamId,
        pokemon: updated,
        preferredPosition: preferredPosition,
        initialMoves: suggested,
      );
      if (err != null && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  Future<void> _editMeta(BuildContext context, TeamModel team) async {
    final nameCtrl = TextEditingController(text: team.name);
    final descCtrl = TextEditingController(text: team.description);
    var ruleset = team.ruleset;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Thông tin đội hình'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên đội'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Ghi chú'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: ruleset,
                decoration: const InputDecoration(labelText: 'Ruleset'),
                items: Ruleset.all
                    .map((r) => DropdownMenuItem(value: r.key, child: Text(r.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => ruleset = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && context.mounted) {
      await context.read<TeamProvider>().updateTeamMeta(
            teamId: team.id,
            name: nameCtrl.text,
            description: descCtrl.text,
            ruleset: ruleset,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final teamProv = context.watch<TeamProvider>();
    final dex = context.watch<PokedexProvider>();
    final team = teamProv.byId(teamId);

    if (team == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Team Editor')),
        body: const Center(child: Text('Đội hình không tồn tại.')),
      );
    }

    final exportText = ShowdownCodec.exportTeam(
      members: team.members,
      resolvePokemon: dex.byId,
    );

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(team.name, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: 'Sửa tên & ruleset',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editMeta(context, team),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Đội hình (6)'),
              Tab(text: 'Phân tích'),
              Tab(text: 'Export'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: 6 Slots Overview
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 6,
              itemBuilder: (context, idx) {
                final pos = idx + 1;
                final member = team.memberAt(pos);
                if (member == null) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _pickPokemon(context, preferredPosition: pos),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 22,
                          horizontal: 16,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_circle_outline,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Slot $pos · Thêm Pokémon',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                final p = dex.byId(member.pokemonId);
                if (p == null) return const SizedBox.shrink();
                final nat = dex.natureBySlug(member.nature);
                final calc = StatCalculator.calculateStats(
                  baseStats: p.baseStats,
                  level: member.level,
                  evs: member.evs,
                  ivs: member.ivs,
                  nature: nat,
                );

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MemberEditorScreen(
                            teamId: team.id,
                            slotId: member.slotId,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          PokemonSprite(url: p.effectiveSprite, size: 58),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      p.displayName,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Lv.${member.level}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 4,
                                  children: p.types
                                      .map((t) => TypeBadge(type: t, compact: true))
                                      .toList(),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${member.ability != null ? AppConstants.titleCase(member.ability!) : 'Chưa chọn Ability'} · ${member.item != null ? AppConstants.titleCase(member.item!) : 'No Item'} · ${AppConstants.titleCase(member.nature)} · EV ${member.evTotal}/510',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                const SizedBox(height: 5),
                                if (member.moves.isEmpty)
                                  Text(
                                    '+ Chạm để chọn 4 kỹ năng chiến đấu',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                  )
                                else
                                  Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children: member.moves.map((mvSlug) {
                                      final mv = dex.moveBySlug(mvSlug);
                                      final color = AppConstants.typeColor(
                                        mv?.type ?? 'normal',
                                      );
                                      return InkWell(
                                        borderRadius: BorderRadius.circular(6),
                                        onTap: () => showMoveDetailSheet(
                                          context,
                                          slug: mvSlug,
                                          move: mv,
                                          pokemonTypes: p.types,
                                          teraType: member.teraType,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                color.withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                              color: color.withValues(
                                                alpha: 0.45,
                                              ),
                                            ),
                                          ),
                                          child: Text(
                                            mv?.displayName ??
                                                AppConstants.titleCase(mvSlug),
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  'HP ${calc['hp']} | Atk ${calc['attack']} | Def ${calc['defense']} | SpA ${calc['special_attack']} | SpD ${calc['special_defense']} | Spe ${calc['speed']}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (act) async {
                              if (act == 'edit') {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => MemberEditorScreen(
                                      teamId: team.id,
                                      slotId: member.slotId,
                                    ),
                                  ),
                                );
                              } else if (act == 'up' && pos > 1) {
                                await teamProv.swapPositions(
                                  team.id,
                                  pos,
                                  pos - 1,
                                );
                              } else if (act == 'down' && pos < 6) {
                                await teamProv.swapPositions(
                                  team.id,
                                  pos,
                                  pos + 1,
                                );
                              } else if (act == 'delete') {
                                await teamProv.removeMember(
                                  team.id,
                                  member.slotId,
                                );
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Cấu hình EV / Move / Item'),
                              ),
                              if (pos > 1)
                                const PopupMenuItem(
                                  value: 'up',
                                  child: Text('Đổi lên trên'),
                                ),
                              if (pos < 6)
                                const PopupMenuItem(
                                  value: 'down',
                                  child: Text('Đổi xuống dưới'),
                                ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  'Xóa khỏi đội',
                                  style: TextStyle(color: Color(0xFFEF4444)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // Tab 2: Live Team Analysis
            TeamAnalysisView(
              members: team.members,
              onAddSuggested: (pokeId) async {
                final p = dex.byId(pokeId);
                if (p == null) return;
                final err = await teamProv.addPokemonToTeam(
                  teamId: team.id,
                  pokemon: p,
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      err ?? 'Đã thêm ${p.displayName} vào đội!',
                    ),
                  ),
                );
              },
            ),

            // Tab 3: Showdown Export
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: SingleChildScrollView(
                          child: SelectableText(
                            exportText.isEmpty
                                ? 'Đội hình đang trống.'
                                : exportText,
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
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: exportText.isEmpty
                        ? null
                        : () {
                            Clipboard.setData(ClipboardData(text: exportText));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Đã copy Showdown Paste!'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Sao chép định dạng Showdown'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
