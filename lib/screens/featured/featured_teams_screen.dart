import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/featured_team_card.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/pokeball_logo.dart';
import '../team_builder/team_editor_screen.dart';
import 'featured_team_detail_screen.dart';

class FeaturedTeamsScreen extends StatefulWidget {
  const FeaturedTeamsScreen({super.key});

  @override
  State<FeaturedTeamsScreen> createState() => _FeaturedTeamsScreenState();
}

class _FeaturedTeamsScreenState extends State<FeaturedTeamsScreen> {
  static const List<String> _archetypes = [
    'Tất cả',
    'Balance',
    'Rain',
    'Sun',
    'Trick Room',
    'Hyper Offense',
  ];

  static const int _pageSize = 6;
  String _selectedFormat = 'Tất cả';
  String _query = '';
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final dex = context.watch<PokedexProvider>();
    final teamProv = context.read<TeamProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final cs = Theme.of(context).colorScheme;

    final sourceTeams = dex.featuredTeams;
    final teams = sourceTeams.where((t) {
      final matchFormat =
          _selectedFormat == 'Tất cả' || t.archetype == _selectedFormat;
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return matchFormat;
      final matchText = t.title.toLowerCase().contains(q) ||
          t.author.toLowerCase().contains(q) ||
          t.tags.any((tag) => tag.toLowerCase().contains(q)) ||
          t.members.any((m) {
            final p = dex.byId(m.pokemonId);
            return p != null && p.displayName.toLowerCase().contains(q);
          });
      return matchFormat && matchText;
    }).toList();

    final totalTeams = teams.length;
    final totalPages = (totalTeams / _pageSize).ceil().clamp(1, 999);
    final safePage = _page.clamp(1, totalPages);
    final start = (safePage - 1) * _pageSize;
    final pageTeams = teams.skip(start).take(_pageSize).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            PokeballLogo(size: 28),
            SizedBox(width: 8),
            Text('PokéForge'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: dex.connectedToServer
                ? 'Đã kết nối server (nhấn để đồng bộ lại)'
                : 'Đồng bộ từ pokeforge_server',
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
                    color: dex.connectedToServer ? const Color(0xFF10B981) : null,
                  ),
            onPressed: dex.isSyncing
                ? null
                : () async {
                    await dex.syncFromServer();
                    if (!context.mounted || dex.syncMessage == null) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(dex.syncMessage!),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
          ),
          IconButton(
            tooltip: 'Đổi Dark / Light Mode',
            icon: Icon(
              themeProv.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: themeProv.toggle,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          // Hero Banner phong cách pokechamp.gg/teams/doubles/featured/
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E2B6B), Color(0xFF5B6CFA), Color(0xFFEF4444)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'FEATURED DOUBLES · META HUB',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Đội hình Doubles\nnổi bật tuần này',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Khám phá spread EV/IV, vật phẩm, rental code và clone thẳng về Team Builder để tùy biến.',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _HeroMetric(
                      label: 'Đội Meta',
                      value: '${sourceTeams.length}',
                    ),
                    const SizedBox(width: 18),
                    _HeroMetric(
                      label: 'Pokédex',
                      value: '${dex.totalCount}',
                    ),
                    const SizedBox(width: 18),
                    const _HeroMetric(label: 'Hệ', value: '18'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Search box
          TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm đội hình, Pokémon (vd: Incineroar, Rain)...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() {
              _query = v;
              _page = 1;
            }),
          ),
          const SizedBox(height: 12),

          // Archetype filter chips
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _archetypes.length,
              separatorBuilder: (c, i) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final f = _archetypes[idx];
                final selected = _selectedFormat == f;
                return ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  onSelected: (_) => setState(() {
                    _selectedFormat = f;
                    _page = 1;
                  }),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          if (dex.isSyncing && teams.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Đang tải đội hình từ pokeforge_server...'),
                  ],
                ),
              ),
            )
          else if (teams.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Không tìm thấy đội hình phù hợp.',
                  style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6)),
                ),
              ),
            )
          else
            ...pageTeams.map(
              (team) => FeaturedTeamCard(
                team: team,
                resolvePokemon: dex.byId,
                resolveItemImage: (slug) => dex.itemBySlug(slug)?.spriteUrl,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FeaturedTeamDetailScreen(team: team),
                    ),
                  );
                },
                onClone: () async {
                  final cloned = await teamProv.cloneFeaturedTeam(team);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Đã clone "${team.title}" về Team Builder!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TeamEditorScreen(teamId: cloned.id),
                    ),
                  );
                },
              ),
            ),
          if (teams.isNotEmpty)
            PaginationBar(
              currentPage: safePage,
              totalPages: totalPages,
              totalItems: totalTeams,
              onPageChanged: (p) => setState(() => _page = p),
            ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;

  const _HeroMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}
