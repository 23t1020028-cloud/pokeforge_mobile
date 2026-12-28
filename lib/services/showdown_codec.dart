import '../core/constants.dart';
import '../models/pokemon_model.dart';
import '../models/team_model.dart';

class ShowdownImportResult {
  final List<TeamPokemonModel> members;
  final List<String> warnings;

  const ShowdownImportResult({required this.members, required this.warnings});
}

/// Xuất / Nhập đội hình chuẩn Pokémon Showdown (port từ `app/services/team_service.py`).
class ShowdownCodec {
  static final Map<String, String> _shortRev = {
    for (final e in AppConstants.statShort.entries) e.value.toLowerCase(): e.key,
  };

  static String exportTeam({
    required List<TeamPokemonModel> members,
    required PokemonModel? Function(int id) resolvePokemon,
  }) {
    final sorted = List<TeamPokemonModel>.from(members)
      ..sort((a, b) => a.position.compareTo(b.position));
    final blocks = <String>[];

    for (final tp in sorted) {
      final p = resolvePokemon(tp.pokemonId);
      if (p == null) continue;
      final head = tp.item != null && tp.item!.isNotEmpty
          ? '${p.displayName} @ ${AppConstants.titleCase(tp.item!)}'
          : p.displayName;
      final lines = <String>[head];
      if (tp.ability != null && tp.ability!.isNotEmpty) {
        lines.add('Ability: ${AppConstants.titleCase(tp.ability!)}');
      }
      lines.add('Level: ${tp.level}');
      if (tp.teraType != null && tp.teraType!.isNotEmpty) {
        lines.add('Tera Type: ${AppConstants.titleCase(tp.teraType!)}');
      }
      final evParts = <String>[];
      for (final k in AppConstants.statKeys) {
        final v = tp.evs[k] ?? 0;
        if (v > 0) evParts.add('$v ${AppConstants.statShort[k]}');
      }
      if (evParts.isNotEmpty) lines.add('EVs: ${evParts.join(' / ')}');
      lines.add('${AppConstants.titleCase(tp.nature)} Nature');
      final ivParts = <String>[];
      for (final k in AppConstants.statKeys) {
        final v = tp.ivs[k] ?? AppConstants.maxIv;
        if (v != AppConstants.maxIv) ivParts.add('$v ${AppConstants.statShort[k]}');
      }
      if (ivParts.isNotEmpty) lines.add('IVs: ${ivParts.join(' / ')}');
      for (final mv in tp.moves) {
        lines.add('- ${AppConstants.titleCase(mv)}');
      }
      blocks.add(lines.join('\n'));
    }

    return blocks.join('\n\n');
  }

  static ShowdownImportResult importTeam({
    required String rawText,
    required PokemonModel? Function(String slug) findPokemonBySlug,
  }) {
    final members = <TeamPokemonModel>[];
    final warnings = <String>[];
    final blocks = rawText
        .trim()
        .split(RegExp(r'\r?\n\s*\r?\n'))
        .where((b) => b.trim().isNotEmpty)
        .take(AppConstants.maxTeamSize);

    var pos = 1;
    for (final block in blocks) {
      final lines = block
          .split(RegExp(r'\r?\n'))
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;

      String head = lines.first;
      String? itemSlug;
      if (head.contains(' @ ')) {
        final parts = head.split(' @ ');
        head = parts.first.trim();
        itemSlug = AppConstants.slugify(parts.sublist(1).join(' @ '));
      }
      head = head.replaceAll(RegExp(r'\s*\([MF]\)\s*$'), '').trim();
      final parenMatch = RegExp(r'\(([^)]+)\)\s*$').firstMatch(head);
      final species = parenMatch != null ? parenMatch.group(1)! : head;
      final pokemon = findPokemonBySlug(AppConstants.slugify(species));
      if (pokemon == null) {
        warnings.add("Không tìm thấy Pokémon '$species' trong dữ liệu hiện tại.");
        continue;
      }

      var level = 50;
      String nature = 'hardy';
      String? ability = pokemon.abilities.isNotEmpty
          ? pokemon.abilities.first.name
          : null;
      String? teraType;
      final evs = TeamPokemonModel.defaultEvs();
      final ivs = TeamPokemonModel.defaultIvs();
      final moves = <String>[];

      for (final line in lines.skip(1)) {
        final low = line.toLowerCase();
        if (low.startsWith('ability:')) {
          ability = AppConstants.slugify(line.substring(8));
        } else if (low.startsWith('level:')) {
          level = (int.tryParse(line.substring(6).trim()) ?? 50).clamp(1, 100);
        } else if (low.startsWith('tera type:')) {
          teraType = AppConstants.slugify(line.substring(10));
        } else if (low.startsWith('evs:')) {
          _parseSpread(line.substring(4), evs, AppConstants.maxEvPerStat);
        } else if (low.startsWith('ivs:')) {
          _parseSpread(line.substring(4), ivs, AppConstants.maxIv);
        } else if (low.endsWith(' nature')) {
          nature = AppConstants.slugify(line.substring(0, line.length - 7));
        } else if (line.startsWith('-')) {
          final slug = AppConstants.slugify(line.substring(1));
          if (slug.isNotEmpty && moves.length < AppConstants.maxMoves) {
            if (!moves.contains(slug)) moves.add(slug);
          }
        }
      }

      members.add(
        TeamPokemonModel(
          slotId: '${DateTime.now().microsecondsSinceEpoch}_$pos',
          pokemonId: pokemon.id,
          position: pos,
          level: level,
          nature: nature,
          ability: ability,
          item: itemSlug,
          teraType: teraType,
          evs: evs,
          ivs: ivs,
          moves: moves,
        ),
      );
      pos++;
    }

    return ShowdownImportResult(members: members, warnings: warnings);
  }

  static void _parseSpread(String raw, Map<String, int> target, int maxVal) {
    for (final part in raw.split('/')) {
      final tokens = part.trim().split(RegExp(r'\s+'));
      if (tokens.length < 2) continue;
      final val = int.tryParse(tokens[0]);
      final key = _shortRev[tokens[1].toLowerCase()];
      if (val != null && key != null) {
        target[key] = val.clamp(0, maxVal);
      }
    }
  }
}
