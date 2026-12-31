import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/pokemon_card.dart';
import '../team_builder/team_editor_screen.dart';
import 'pokemon_detail_screen.dart';

class PokedexScreen extends StatefulWidget {
  const PokedexScreen({super.key});

  @override
  State<PokedexScreen> createState() => _PokedexScreenState();
}

class _PokedexScreenState extends State<PokedexScreen> {
  static const int _pageSize = 24;
  final _searchCtrl = TextEditingController();
  int _page = 1;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showFilterSheet(BuildContext context, PokedexProvider dex) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Bộ lọc & Sắp xếp',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          dex.clearFilters();
                          _searchCtrl.clear();
                          setModalState(() {});
                        },
                        child: const Text('Đặt lại'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sắp xếp',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final entry in {
                        PokedexSort.dexAsc: '#Dex',
                        PokedexSort.nameAsc: 'A → Z',
                        PokedexSort.bstDesc: 'BST ↓',
                        PokedexSort.speedDesc: 'Speed ↓',
                        PokedexSort.attackDesc: 'Atk ↓',
                        PokedexSort.spAtkDesc: 'SpA ↓',
                      }.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: dex.sort == entry.key,
                          onSelected: (_) {
                            dex.setSort(entry.key);
                            setModalState(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Hệ Pokémon',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Tất cả'),
                        selected: dex.selectedType == null,
                        onSelected: (_) {
                          dex.setType(null);
                          setModalState(() {});
                        },
                      ),
                      ...AppConstants.types.map(
                        (t) => ChoiceChip(
                          label: Text(AppConstants.titleCase(t)),
                          selected: dex.selectedType == t,
                          onSelected: (_) {
                            dex.setType(dex.selectedType == t ? null : t);
                            setModalState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: dex.onlyFavorites,
                    title: const Text('Chỉ hiện Pokémon yêu thích'),
                    onChanged: (v) {
                      dex.setOnlyFavorites(v);
                      setModalState(() {});
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: dex.onlyLegendary,
                    title: const Text('Chỉ hiện Legendary / Mythical'),
                    onChanged: (v) {
                      dex.setOnlyLegendary(v);
                      setModalState(() {});
                    },
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Áp dụng'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dex = context.watch<PokedexProvider>();
    final teamProv = context.read<TeamProvider>();
    final items = dex.filteredPokemon;
    final totalItems = items.length;
    final totalPages = (totalItems / _pageSize).ceil().clamp(1, 999);
    final safePage = _page.clamp(1, totalPages);
    final start = (safePage - 1) * _pageSize;
    final pageItems = items.skip(start).take(_pageSize).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Pokédex (${dex.totalCount})'),
        actions: [
          IconButton(
            tooltip: 'Đồng bộ từ pokeforge_server',
            icon: dex.isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    dex.connectedToServer
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_download_outlined,
                  ),
            onPressed: dex.isSyncing
                ? null
                : () async {
                    await dex.syncFromServer();
                    if (!context.mounted) return;
                    if (dex.syncMessage != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(dex.syncMessage!),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
          ),
          IconButton(
            tooltip: 'Bộ lọc & sắp xếp',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showFilterSheet(context, dex),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Tìm tên, #Dex hoặc Ability...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          dex.setSearch('');
                        },
                      )
                    : null,
              ),
              onChanged: dex.setSearch,
            ),
          ),
          if (dex.selectedType != null || dex.onlyFavorites || dex.onlyLegendary)
            SizedBox(
              height: 34,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                children: [
                  if (dex.selectedType != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InputChip(
                        label: Text(AppConstants.titleCase(dex.selectedType!)),
                        onDeleted: () => dex.setType(null),
                      ),
                    ),
                  if (dex.onlyFavorites)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InputChip(
                        label: const Text('Yêu thích'),
                        onDeleted: () => dex.setOnlyFavorites(false),
                      ),
                    ),
                  if (dex.onlyLegendary)
                    InputChip(
                      label: const Text('Legendary'),
                      onDeleted: () => dex.setOnlyLegendary(false),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.search_off_rounded, size: 48),
                          const SizedBox(height: 8),
                          const Text(
                            'Không tìm thấy Pokémon trong bộ nhớ cục bộ.',
                            textAlign: TextAlign.center,
                          ),
                          if (_searchCtrl.text.trim().isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: dex.isSyncing
                                  ? null
                                  : () async {
                                      final found = await dex
                                          .fetchSingleFromServer(
                                        _searchCtrl.text.trim(),
                                      );
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            found != null
                                                ? 'Đã tải ${found.displayName} từ server!'
                                                : 'Không tìm thấy trên server.',
                                          ),
                                        ),
                                      );
                                    },
                              icon: const Icon(Icons.cloud_download),
                              label: Text(
                                'Tìm "${_searchCtrl.text.trim()}" trên server',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 680 ? 3 : 2;
                      final ratio = constraints.maxWidth >= 680 ? 0.88 : 0.78;
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: ratio,
                        ),
                        itemCount: pageItems.length,
                        itemBuilder: (context, idx) {
                          final p = pageItems[idx];
                          return PokemonCard(
                            pokemon: p,
                            isFavorite: dex.isFavorite(p.id),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PokemonDetailScreen(pokemon: p),
                                ),
                              );
                            },
                            onToggleFavorite: () => dex.toggleFavorite(p.id),
                            onQuickAdd: () async {
                              var target = teamProv.defaultTeam;
                              target ??= await teamProv.createTeam(
                                name: 'Đội của tôi',
                              );
                              final updated =
                                  await dex.ensureMovesForPokemon(p);
                              final suggested = dex.suggestMovesFor(updated);
                              final err = await teamProv.addPokemonToTeam(
                                teamId: target.id,
                                pokemon: updated,
                                initialMoves: suggested,
                              );
                              if (!context.mounted) return;
                              if (err != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(err),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Đã thêm ${p.displayName} vào "${target.name}".',
                                    ),
                                    action: SnackBarAction(
                                      label: 'Mở',
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => TeamEditorScreen(
                                              teamId: target!.id,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: items.isEmpty
          ? null
          : PaginationBar(
              currentPage: safePage,
              totalPages: totalPages,
              totalItems: totalItems,
              onPageChanged: (p) => setState(() => _page = p),
            ),
    );
  }
}
