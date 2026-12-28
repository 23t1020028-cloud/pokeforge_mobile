import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/pokemon_model.dart';

/// Client PokéAPI v2 (chuyển từ `app/services/pokeapi_service.py`).
/// Tải Pokémon trực tiếp theo lô / theo tìm kiếm tên hoặc số Dex với timeout an toàn.
class PokeApiService {
  final http.Client _client;

  PokeApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<PokemonModel?> fetchPokemon(String idOrName) async {
    final key = AppConstants.slugify(idOrName);
    if (key.isEmpty) return null;
    try {
      final uri = Uri.parse('${AppConstants.pokeApiBaseUrl}/pokemon/$key');
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final p = Map<String, dynamic>.from(jsonDecode(res.body));

      Map<String, dynamic>? species;
      try {
        final sUri = Uri.parse('${AppConstants.pokeApiBaseUrl}/pokemon-species/${p['id']}');
        final sRes = await _client.get(sUri).timeout(const Duration(seconds: 8));
        if (sRes.statusCode == 200) {
          species = Map<String, dynamic>.from(jsonDecode(sRes.body));
        }
      } catch (_) {}

      return _normalizePokemon(p, species);
    } catch (_) {
      return null;
    }
  }

  Future<List<PokemonModel>> fetchBatch({int offset = 0, int limit = 12}) async {
    try {
      final listUri = Uri.parse(
        '${AppConstants.pokeApiBaseUrl}/pokemon?limit=$limit&offset=$offset',
      );
      final res = await _client.get(listUri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final results = json['results'] as List? ?? [];

      final futures = results.map((entry) {
        final name = entry['name']?.toString() ?? '';
        return fetchPokemon(name);
      });
      final fetched = await Future.wait(futures);
      return fetched.whereType<PokemonModel>().toList();
    } catch (_) {
      return [];
    }
  }

  PokemonModel _normalizePokemon(
    Map<String, dynamic> p,
    Map<String, dynamic>? species,
  ) {
    final stats = <String, int>{};
    for (final s in (p['stats'] as List? ?? [])) {
      final key = s['stat']['name'].toString().replaceAll('-', '_');
      stats[key] = (s['base_stat'] as num).toInt();
    }

    final types = (p['types'] as List? ?? [])
        .map((t) => t['type']['name'].toString())
        .toList();

    final abilities = (p['abilities'] as List? ?? [])
        .map(
          (a) => PokemonAbilitySlot(
            name: a['ability']['name'].toString(),
            isHidden: a['is_hidden'] == true,
          ),
        )
        .toList();

    final moves = (p['moves'] as List? ?? [])
        .map((m) => m['move']['name'].toString())
        .take(40)
        .toList();

    String genus = '';
    String description = '';
    if (species != null) {
      for (final g in (species['genera'] as List? ?? [])) {
        if (g['language']?['name'] == 'en') {
          genus = g['genus'].toString();
        }
      }
      for (final f in (species['flavor_text_entries'] as List? ?? [])) {
        if (f['language']?['name'] == 'en') {
          description = f['flavor_text']
              .toString()
              .replaceAll(RegExp(r'[\f\n\r]+'), ' ')
              .trim();
        }
      }
    }

    final sprites = p['sprites'] as Map<String, dynamic>?;
    final other = sprites?['other'] as Map<String, dynamic>?;
    final art = other?['official-artwork'] as Map<String, dynamic>?;

    return PokemonModel(
      id: (p['id'] as num).toInt(),
      name: p['name'].toString(),
      types: types,
      baseStats: stats,
      abilities: abilities,
      learnableMoves: moves,
      height: (p['height'] as num?)?.toInt() ?? 10,
      weight: (p['weight'] as num?)?.toInt() ?? 100,
      generation: species?['generation']?['name']?.toString() ?? 'generation-i',
      genus: genus,
      description: description,
      isLegendary: species?['is_legendary'] == true,
      isMythical: species?['is_mythical'] == true,
      isBaby: species?['is_baby'] == true,
      spriteUrl: sprites?['front_default']?.toString(),
      artworkUrl: art?['front_default']?.toString(),
    );
  }
}
