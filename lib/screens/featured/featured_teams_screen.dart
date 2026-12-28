import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/featured_teams_data.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/featured_team_card.dart';
import '../team_builder/team_editor_screen.dart';
import 'featured_team_detail_screen.dart';

class FeaturedTeamsScreen extends StatefulWidget {
  const FeaturedTeamsScreen({super.key});

  @override
  State<FeaturedTeamsScreen> createState() => _FeaturedTeamsScreenState();
}

class _FeaturedTeamsScreenState extends State<FeaturedTeamsScreen> {
  String _selectedFormat = 'Tất cả';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final dex = context.watch<PokedexProvider>();
    final teamProv = context.read<TeamProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final cs = Theme.of(context).colorScheme;

    final teams = FeaturedTeamsData.teams.where((t) {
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

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5B6CFA), Color(0xFFFF5A5F)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            const Text('PokéForge'),
          ],
        ),
        actions: [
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
                      value: '${FeaturedTeamsData.teams.length}',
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
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),

          // Archetype filter chips
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: FeaturedTeamsData.formats.length,
              separatorBuilder: (c, i) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final f = FeaturedTeamsData.formats[idx];
                final selected = _selectedFormat == f;
                return ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedFormat = f),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          if (teams.isEmpty)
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
            ...teams.map(
              (team) => FeaturedTeamCard(
                team: team,
                resolvePokemon: dex.byId,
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
