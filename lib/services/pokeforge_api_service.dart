import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/database_models.dart';
import '../models/pokemon_model.dart';
import '../models/team_model.dart';

/// Client kết nối tới backend thật `pokeforge_server`
/// (https://pokeforge-server.onrender.com/api/v1).
class PokeforgeApiService {
  final http.Client _client;
  final String baseUrl;

  PokeforgeApiService({
    http.Client? client,
    this.baseUrl = AppConstants.serverApiBaseUrl,
  }) : _client = client ?? http.Client();

  Future<bool> checkHealth() async {
    try {
      final res = await _client
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 12));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> _fetchAllPages(
    String path, {
    int perPage = 100,
    int maxPages = 10,
  }) async {
    final all = <Map<String, dynamic>>[];
    for (var page = 1; page <= maxPages; page++) {
      try {
        final sep = path.contains('?') ? '&' : '?';
        final uri = Uri.parse('$baseUrl$path${sep}page=$page&per_page=$perPage');
        final res = await _client.get(uri).timeout(const Duration(seconds: 20));
        if (res.statusCode != 200) break;
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>?;
        final items = data?['items'] as List? ?? [];
        for (final raw in items) {
          if (raw is Map) all.add(Map<String, dynamic>.from(raw));
        }
        final pagination = data?['pagination'] as Map<String, dynamic>?;
        final hasNext = pagination?['has_next'] == true;
        if (!hasNext || items.isEmpty) break;
      } catch (_) {
        break;
      }
    }
    return all;
  }

  Future<List<PokemonModel>> fetchAllPokemon() async {
    final rows = await _fetchAllPages('/pokemon', perPage: 100, maxPages: 10);
    return rows.map(_mapPokemon).toList();
  }

  Future<PokemonModel?> fetchPokemonByQuery(String query) async {
    final q = query.trim();
    if (q.isEmpty) return null;
    try {
      final uri = Uri.parse(
        '$baseUrl/pokemon?search=${Uri.encodeQueryComponent(q)}&per_page=1',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final items = (body['data']?['items'] as List?) ?? [];
      if (items.isEmpty) return null;
      return _mapPokemon(Map<String, dynamic>.from(items.first as Map));
    } catch (_) {
      return null;
    }
  }

  Future<List<MoveModel>> fetchAllMoves() async {
    final rows = await _fetchAllPages('/moves', perPage: 100, maxPages: 10);
    return rows.map(_mapMove).toList();
  }

  Future<List<HeldItemModel>> fetchAllItems() async {
    final rows = await _fetchAllPages('/items', perPage: 100, maxPages: 5);
    return rows.map(_mapItem).toList();
  }

  Future<List<AbilityModel>> fetchAllAbilities() async {
    final rows = await _fetchAllPages('/abilities', perPage: 100, maxPages: 5);
    return rows.map(_mapAbility).toList();
  }

  Future<List<FeaturedTeamModel>> fetchFeaturedTeams({
    required List<PokemonModel> catalog,
    required List<HeldItemModel> items,
  }) async {
    final rows =
        await _fetchAllPages('/featured-teams', perPage: 100, maxPages: 3);

    final pokemonBySlug = <String, PokemonModel>{};
    for (final p in catalog) {
      pokemonBySlug[AppConstants.slugify(p.name)] = p;
    }
    final itemSlugs = items.map((i) => AppConstants.slugify(i.name)).toSet();
    final typeSet = AppConstants.types.toSet();

    return rows.map((row) {
      final id = row['id'].toString();
      final title = (row['title'] ?? 'Featured Team').toString();
      final rentalCode = (row['rental_code'] ?? '').toString();
      final authorLinks = (row['author_links'] as List? ?? []);
      final author = authorLinks.isNotEmpty
          ? (authorLinks.first['text'] ?? 'PokéChamp').toString()
          : (row['source'] ?? 'PokéChamp').toString();
      final alts = (row['image_alts'] as List? ?? [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();

      // Parse image_alts: [type1, (type2), pokemonName, itemName, ...]
      final members = <TeamPokemonModel>[];
      var pos = 1;
      for (var i = 0; i < alts.length && members.length < 6; i++) {
        final slug = AppConstants.slugify(alts[i]);
        if (typeSet.contains(slug)) continue;
        final poke = pokemonBySlug[slug];
        if (poke != null) {
          String? heldItem;
          if (i + 1 < alts.length) {
            final nextSlug = AppConstants.slugify(alts[i + 1]);
            if (itemSlugs.contains(nextSlug)) {
              heldItem = nextSlug;
              i++;
            }
          }
          members.add(
            TeamPokemonModel(
              slotId: 'srv_${id}_$pos',
              pokemonId: poke.id,
              position: pos,
              level: 50,
              nature: 'hardy',
              ability: poke.abilities.isNotEmpty ? poke.abilities.first.name : null,
              item: heldItem,
              teraType: poke.types.isNotEmpty ? poke.types.first : null,
              evs: TeamPokemonModel.defaultEvs(),
              ivs: TeamPokemonModel.defaultIvs(),
              moves: poke.learnableMoves.take(4).toList(),
            ),
          );
          pos++;
        }
      }

      return FeaturedTeamModel(
        id: 'server_$id',
        title: title,
        author: author,
        format: 'Doubles · Champions',
        archetype: _guessArchetype(title),
        rentalCode: rentalCode,
        eventTag: (row['source'] ?? 'PokeChamp').toString(),
        winRate: 0.0,
        summary: _cleanText(row['summary'] ?? row['description']),
        tags: ['Doubles', if (rentalCode.isNotEmpty) rentalCode],
        members: members,
      );
    }).toList();
  }

  String _guessArchetype(String title) {
    final t = title.toLowerCase();
    if (t.contains('rain')) return 'Rain';
    if (t.contains('sun') || t.contains('zard')) return 'Sun';
    if (t.contains('trick room') || t.contains('room')) return 'Trick Room';
    if (t.contains('offense') || t.contains('hyper')) return 'Hyper Offense';
    return 'Balance';
  }

  PokemonModel _mapPokemon(Map<String, dynamic> row) {
    final knownTypes = AppConstants.types.toSet();
    final types = <String>[];
    for (final rawType in (row['types'] as List? ?? [])) {
      if (rawType is Map) {
        final slug = (rawType['slug'] ?? rawType['name'] ?? '')
            .toString()
            .toLowerCase();
        // Server có dạng gộp "grass-poison" -> tách thành ["grass", "poison"]
        for (final part in slug.split(RegExp(r'[-\s/]+'))) {
          if (knownTypes.contains(part) && !types.contains(part)) {
            types.add(part);
          }
        }
      } else {
        final slug = rawType.toString().toLowerCase();
        if (knownTypes.contains(slug) && !types.contains(slug)) {
          types.add(slug);
        }
      }
    }

    final rawStats = row['stats'] as Map? ?? {};
    final baseStats = <String, int>{};
    rawStats.forEach((k, v) {
      final key = k.toString().toLowerCase().replaceAll('-', '_');
      if (v is num) baseStats[key] = v.toInt();
    });

    final abilities = <PokemonAbilitySlot>[];
    for (final rawAb in (row['abilities'] as List? ?? [])) {
      if (rawAb is Map) {
        abilities.add(
          PokemonAbilitySlot(
            name: (rawAb['slug'] ?? rawAb['name'] ?? '').toString(),
            isHidden: rawAb['is_hidden'] == true,
          ),
        );
      }
    }

    // Server lưu height (m) & weight (kg); PokemonModel đang quy ước decimetres & hectograms.
    final rawHeight = row['height'];
    final rawWeight = row['weight'];
    final heightDm = rawHeight is num ? (rawHeight * 10).round() : 10;
    final weightHg = rawWeight is num ? (rawWeight * 10).round() : 100;

    final rawGen = row['generation'];
    final generation = rawGen != null
        ? (rawGen is int ? 'generation-$rawGen' : rawGen.toString())
        : 'generation-i';

    final id = (row['id'] as num?)?.toInt() ?? 0;
    final nationalId = (row['national_id'] as num?)?.toInt() ?? id;
    // Dùng sprite/artwork CORS-friendly theo national_id (assets.pokechamp.gg chặn CORS trên Flutter Web).
    final spriteUrl = AppConstants.pokemonSpriteUrl(nationalId);
    final artworkUrl = AppConstants.pokemonArtworkUrl(nationalId);

    final rawMoves = (row['moves'] ?? row['learnable_moves']) as List? ?? const [];
    final parsedMoves = rawMoves
        .map((m) => m is Map
            ? (m['slug'] ?? m['name'] ?? '').toString()
            : m.toString())
        .map(AppConstants.slugify)
        .where((s) => s.isNotEmpty)
        .toList();

    return PokemonModel(
      id: id,
      nationalId: nationalId,
      name: (row['slug'] ?? row['name'] ?? 'pokemon-$id').toString(),
      types: types,
      baseStats: baseStats,
      abilities: abilities,
      learnableMoves: parsedMoves,
      height: heightDm,
      weight: weightHg,
      generation: generation,
      genus: (row['genus'] ?? '').toString(),
      description: _cleanText(row['description']),
      isLegendary: row['is_legendary'] == true,
      isMythical: row['is_mythical'] == true,
      spriteUrl: spriteUrl,
      artworkUrl: artworkUrl,
    );
  }

  /// Tải danh sách chiêu thức (learnset) của 1 Pokémon từ PokéAPI v2 (hỗ trợ CORS)
  /// vì endpoint `/pokemon` trên `pokeforge_server` chưa trả mảng moves.
  Future<List<PokemonMoveEntry>> fetchPokemonLearnset(
    PokemonModel pokemon,
  ) async {
    final candidates = <String>[
      ..._pokeApiSlugCandidates(pokemon.name),
      pokemon.effectiveNationalId.toString(),
    ];

    final seen = <String>{};
    for (final key in candidates) {
      if (key.isEmpty || !seen.add(key)) continue;
      try {
        final uri = Uri.parse('https://pokeapi.co/api/v2/pokemon/$key');
        final res =
            await _client.get(uri).timeout(const Duration(seconds: 12));
        if (res.statusCode != 200) continue;
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final rawMoves = body['moves'] as List? ?? const [];
        if (rawMoves.isEmpty) continue;

        final entries = <PokemonMoveEntry>[];
        for (final item in rawMoves) {
          if (item is! Map) continue;
          final moveMap = item['move'] as Map?;
          final slug = AppConstants.slugify(
            (moveMap?['name'] ?? '').toString(),
          );
          if (slug.isEmpty) continue;

          final details = item['version_group_details'] as List? ?? const [];
          var bestMethod = 'other';
          var bestLevel = 0;
          var bestRank = 99;

          for (final d in details) {
            if (d is! Map) continue;
            final methodMap = d['move_learn_method'] as Map?;
            final method = (methodMap?['name'] ?? 'other').toString();
            final lv = (d['level_learned_at'] as num?)?.toInt() ?? 0;
            final rank = _learnMethodRank(method);
            if (rank < bestRank ||
                (rank == bestRank && method == 'level-up' && lv > bestLevel)) {
              bestRank = rank;
              bestMethod = method;
              bestLevel = lv;
            }
          }

          entries.add(
            PokemonMoveEntry(
              slug: slug,
              learnMethod: bestMethod,
              level: bestLevel,
            ),
          );
        }

        entries.sort((a, b) {
          final rA = _learnMethodRank(a.learnMethod);
          final rB = _learnMethodRank(b.learnMethod);
          if (rA != rB) return rA.compareTo(rB);
          if (a.learnMethod == 'level-up' && a.level != b.level) {
            return a.level.compareTo(b.level);
          }
          return a.slug.compareTo(b.slug);
        });

        return entries;
      } catch (_) {
        continue;
      }
    }
    return const [];
  }

  int _learnMethodRank(String method) {
    switch (method) {
      case 'level-up':
        return 0;
      case 'machine':
        return 1;
      case 'tutor':
        return 2;
      case 'egg':
        return 3;
      default:
        return 4;
    }
  }

  List<String> _pokeApiSlugCandidates(String rawSlug) {
    final s = AppConstants.slugify(rawSlug);
    if (s.isEmpty) return const [];
    final out = <String>[];
    if (s.startsWith('mega-')) {
      final rest = s.substring(5);
      if (rest.endsWith('-x') || rest.endsWith('-y')) {
        final suffix = rest.substring(rest.length - 2);
        final base = rest.substring(0, rest.length - 2);
        out.add('$base-mega$suffix');
        out.add(base);
      } else {
        out.add('$rest-mega');
        out.add(rest);
      }
    } else if (s.startsWith('alolan-')) {
      final base = s.substring(7);
      out.add('$base-alola');
      out.add(base);
    } else if (s.startsWith('galarian-')) {
      final base = s.substring(9);
      out.add('$base-galar');
      out.add(base);
    } else if (s.startsWith('hisuian-')) {
      final base = s.substring(8);
      out.add('$base-hisui');
      out.add(base);
    } else if (s.startsWith('paldean-')) {
      final base = s.substring(8);
      out.add('$base-paldea');
      out.add(base);
    }
    out.add(s);
    return out;
  }

  String _cleanText(Object? raw) {
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty || s == '???') return '';
    return s.replaceAll('???s', "'s").replaceAll('???', '—');
  }

  MoveModel _mapMove(Map<String, dynamic> row) {
    final typeMap = row['type'] as Map?;
    final typeSlug =
        (typeMap?['slug'] ?? typeMap?['name'] ?? 'normal').toString().toLowerCase();
    final category = (row['category'] ?? 'status').toString().toLowerCase();
    return MoveModel(
      name: (row['slug'] ?? row['name'] ?? '').toString(),
      type: AppConstants.types.contains(typeSlug) ? typeSlug : 'normal',
      category: category,
      power: (row['power'] as num?)?.toInt(),
      accuracy: (row['accuracy'] as num?)?.toInt(),
      pp: (row['pp'] as num?)?.toInt() ?? 15,
      priority: (row['priority'] as num?)?.toInt() ?? 0,
      target: _cleanText(row['target']),
      description: _cleanText(row['description']),
    );
  }

  HeldItemModel _mapItem(Map<String, dynamic> row) {
    final slug = (row['slug'] ?? row['name'] ?? '').toString();
    return HeldItemModel(
      name: slug,
      category: (row['category'] ?? 'Held Item').toString(),
      description: _cleanText(row['description']),
      // Dùng sprite CORS-friendly (assets.pokechamp.gg chặn CORS trên Flutter Web).
      imageUrl: AppConstants.itemSpriteUrl(slug),
    );
  }

  AbilityModel _mapAbility(Map<String, dynamic> row) {
    return AbilityModel(
      name: (row['slug'] ?? row['name'] ?? '').toString(),
      description: _cleanText(row['description']),
      pokemonCount: (row['pokemon_count'] as num?)?.toInt(),
    );
  }
}
