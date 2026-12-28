import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/team_model.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/pokemon_sprite.dart';
import 'team_editor_screen.dart';

class TeamListScreen extends StatelessWidget {
  const TeamListScreen({super.key});

  Future<void> _showCreateDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var ruleset = 'level_50';

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Tạo đội hình mới'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên đội hình',
                  hintText: 'vd: Rain Balance VGC',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú (tùy chọn)',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: ruleset,
                decoration: const InputDecoration(labelText: 'Ruleset'),
                items: Ruleset.all
                    .map(
                      (r) => DropdownMenuItem(
                        value: r.key,
                        child: Text(r.label),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setStateDialog(() => ruleset = v);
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
              child: const Text('Tạo'),
            ),
          ],
        ),
      ),
    );

    if (created == true && context.mounted) {
      final team = await context.read<TeamProvider>().createTeam(
            name: nameCtrl.text,
            ruleset: ruleset,
            description: descCtrl.text,
          );
      if (!context.mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TeamEditorScreen(teamId: team.id)),
      );
    }
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final nameCtrl = TextEditingController(text: 'Showdown Team');
    final pasteCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nhập từ Pokémon Showdown'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên đội'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pasteCtrl,
                maxLines: 8,
                decoration: const InputDecoration(
                  hintText: 'Dán định dạng Showdown tại đây...',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Nhập'),
          ),
        ],
      ),
    );

    if (ok == true && pasteCtrl.text.trim().isNotEmpty && context.mounted) {
      final dex = context.read<PokedexProvider>();
      final result = await context.read<TeamProvider>().importShowdown(
            name: nameCtrl.text,
            text: pasteCtrl.text,
            findPokemonBySlug: dex.bySlug,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã nhập ${result.team.members.length} Pokémon'
            '${result.warnings.isNotEmpty ? ' (${result.warnings.length} cảnh báo)' : ''}.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TeamEditorScreen(teamId: result.team.id),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final teamProv = context.watch<TeamProvider>();
    final dex = context.watch<PokedexProvider>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Builder'),
        actions: [
          IconButton(
            tooltip: 'Nhập từ Showdown',
            icon: const Icon(Icons.paste_rounded),
            onPressed: () => _showImportDialog(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Đội mới'),
      ),
      body: teamProv.teams.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.groups_outlined,
                      size: 56,
                      color: cs.primary.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Chưa có đội hình nào',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tạo đội mới, nhập từ Showdown hoặc clone từ tab Featured.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
              itemCount: teamProv.teams.length,
              itemBuilder: (context, idx) {
                final team = teamProv.teams[idx];
                final ruleset = Ruleset.byKey(team.ruleset);
                final sorted = team.sortedMembers;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TeamEditorScreen(teamId: team.id),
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
                              Expanded(
                                child: Text(
                                  team.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (team.isDefault)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cs.primary.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Mặc định',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: cs.primary,
                                    ),
                                  ),
                                ),
                              PopupMenuButton<String>(
                                onSelected: (action) async {
                                  if (action == 'default') {
                                    await teamProv.setDefault(team.id);
                                  } else if (action == 'copy') {
                                    await teamProv.copyTeam(team.id);
                                  } else if (action == 'delete') {
                                    await teamProv.deleteTeam(team.id);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'default',
                                    child: Text('Đặt làm mặc định'),
                                  ),
                                  PopupMenuItem(
                                    value: 'copy',
                                    child: Text('Sao chép đội'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'Xóa đội',
                                      style: TextStyle(color: Color(0xFFEF4444)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Text(
                            '${team.members.length}/6 Pokémon · ${ruleset.label}',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: List.generate(6, (slotIdx) {
                              final pos = slotIdx + 1;
                              final member = sorted
                                  .where((m) => m.position == pos)
                                  .firstOrNull;
                              final p = member != null
                                  ? dex.byId(member.pokemonId)
                                  : null;
                              return Expanded(
                                child: Container(
                                  height: 48,
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  decoration: BoxDecoration(
                                    color: cs.onSurface.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: cs.outline.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: p != null
                                      ? PokemonSprite(
                                          url: p.effectiveSprite,
                                          size: 40,
                                        )
                                      : Icon(
                                          Icons.add,
                                          size: 16,
                                          color: cs.onSurface
                                              .withValues(alpha: 0.3),
                                        ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
