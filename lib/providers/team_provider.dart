import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../data/featured_teams_data.dart';
import '../models/pokemon_model.dart';
import '../models/team_model.dart';
import '../services/showdown_codec.dart';
import '../services/storage_service.dart';

class TeamProvider extends ChangeNotifier {
  final StorageService _storage;

  String _userKey = 'guest';
  List<TeamModel> _teams = [];
  int _clonedCount = 0;

  TeamProvider(this._storage) {
    loadForUser('guest');
  }

  List<TeamModel> get teams => List.unmodifiable(_teams);
  int get clonedCount => _clonedCount;

  TeamModel? byId(String id) {
    for (final t in _teams) {
      if (t.id == id) return t;
    }
    return null;
  }

  TeamModel? get defaultTeam {
    for (final t in _teams) {
      if (t.isDefault) return t;
    }
    return _teams.isNotEmpty ? _teams.first : null;
  }

  Future<void> loadForUser(String userKey) async {
    _userKey = userKey;
    final rawTeams = await _storage.loadTeams(userKey);
    _clonedCount = await _storage.loadClonedCount();

    if (rawTeams.isEmpty) {
      // Khởi tạo sẵn 1 đội mẫu từ Featured Team đầu tiên để người dùng trải nghiệm Team Builder ngay.
      final seed = FeaturedTeamsData.teams.first;
      _teams = [
        TeamModel(
          id: 'team_starter_${userKey}_1',
          name: seed.title,
          description: seed.summary,
          ruleset: 'level_50',
          isDefault: true,
          members: seed.members
              .map(
                (m) => m.copyWith(),
              )
              .toList(),
          updatedAtIso: DateTime.now().toIso8601String(),
          sourceFeaturedId: seed.id,
        ),
      ];
      await _persist();
    } else {
      _teams = rawTeams.map(TeamModel.fromJson).toList();
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    await _storage.saveTeams(
      _userKey,
      _teams.map((t) => t.toJson()).toList(),
    );
  }

  String _newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  Future<TeamModel> createTeam({
    required String name,
    String ruleset = 'level_50',
    String description = '',
  }) async {
    final team = TeamModel(
      id: _newId('team'),
      name: name.trim().isEmpty ? 'Đội hình mới' : name.trim(),
      description: description.trim(),
      ruleset: ruleset,
      isDefault: _teams.isEmpty,
      members: const [],
      updatedAtIso: DateTime.now().toIso8601String(),
    );
    _teams.insert(0, team);
    await _persist();
    notifyListeners();
    return team;
  }

  Future<TeamModel> cloneFeaturedTeam(FeaturedTeamModel featured) async {
    final clonedMembers = featured.members
        .map(
          (m) => TeamPokemonModel(
            slotId: _newId('slot_${m.position}'),
            pokemonId: m.pokemonId,
            position: m.position,
            level: m.level,
            nature: m.nature,
            ability: m.ability,
            item: m.item,
            teraType: m.teraType,
            evs: Map<String, int>.from(m.evs),
            ivs: Map<String, int>.from(m.ivs),
            moves: List<String>.from(m.moves),
          ),
        )
        .toList();

    final team = TeamModel(
      id: _newId('team'),
      name: '${featured.title} (Clone)',
      description: '${featured.format} · ${featured.rentalCode}',
      ruleset: 'level_50',
      isDefault: _teams.isEmpty,
      members: clonedMembers,
      updatedAtIso: DateTime.now().toIso8601String(),
      sourceFeaturedId: featured.id,
    );
    _teams.insert(0, team);
    _clonedCount++;
    await _storage.incrementClonedCount();
    await _persist();
    notifyListeners();
    return team;
  }

  Future<TeamModel> copyTeam(String teamId) async {
    final src = byId(teamId)!;
    final copied = TeamModel(
      id: _newId('team'),
      name: '${src.name} (copy)',
      description: src.description,
      ruleset: src.ruleset,
      isDefault: false,
      members: src.members
          .map(
            (m) => TeamPokemonModel(
              slotId: _newId('slot_${m.position}'),
              pokemonId: m.pokemonId,
              position: m.position,
              level: m.level,
              nature: m.nature,
              ability: m.ability,
              item: m.item,
              teraType: m.teraType,
              evs: Map<String, int>.from(m.evs),
              ivs: Map<String, int>.from(m.ivs),
              moves: List<String>.from(m.moves),
            ),
          )
          .toList(),
      updatedAtIso: DateTime.now().toIso8601String(),
    );
    _teams.insert(0, copied);
    await _persist();
    notifyListeners();
    return copied;
  }

  Future<void> updateTeamMeta({
    required String teamId,
    required String name,
    required String description,
    required String ruleset,
  }) async {
    final idx = _teams.indexWhere((t) => t.id == teamId);
    if (idx < 0) return;
    _teams[idx] = _teams[idx].copyWith(
      name: name.trim().isEmpty ? _teams[idx].name : name.trim(),
      description: description.trim(),
      ruleset: ruleset,
    );
    await _persist();
    notifyListeners();
  }

  Future<void> setDefault(String teamId) async {
    _teams = _teams
        .map((t) => t.copyWith(isDefault: t.id == teamId, updatedAtIso: t.updatedAtIso))
        .toList();
    await _persist();
    notifyListeners();
  }

  Future<void> deleteTeam(String teamId) async {
    final wasDefault = byId(teamId)?.isDefault ?? false;
    _teams.removeWhere((t) => t.id == teamId);
    if (wasDefault && _teams.isNotEmpty) {
      _teams[0] = _teams[0].copyWith(isDefault: true);
    }
    await _persist();
    notifyListeners();
  }

  Future<String?> addPokemonToTeam({
    required String teamId,
    required PokemonModel pokemon,
    int? preferredPosition,
  }) async {
    final idx = _teams.indexWhere((t) => t.id == teamId);
    if (idx < 0) return 'Không tìm thấy đội hình.';
    final team = _teams[idx];
    final used = team.members.map((m) => m.position).toSet();
    if (used.length >= AppConstants.maxTeamSize) {
      return 'Đội hình đã đủ 6 Pokémon.';
    }
    int pos;
    if (preferredPosition != null &&
        preferredPosition >= 1 &&
        preferredPosition <= AppConstants.maxTeamSize &&
        !used.contains(preferredPosition)) {
      pos = preferredPosition;
    } else {
      pos = List.generate(AppConstants.maxTeamSize, (i) => i + 1)
          .firstWhere((p) => !used.contains(p));
    }

    final ruleset = Ruleset.byKey(team.ruleset);
    final defaultAbility = pokemon.abilities.isNotEmpty
        ? pokemon.abilities.first.name
        : null;
    final member = TeamPokemonModel(
      slotId: _newId('slot'),
      pokemonId: pokemon.id,
      position: pos,
      level: ruleset.maxLevel < 50 ? ruleset.maxLevel : 50,
      nature: 'hardy',
      ability: defaultAbility,
      teraType: pokemon.types.isNotEmpty ? pokemon.types.first : null,
      evs: TeamPokemonModel.defaultEvs(),
      ivs: TeamPokemonModel.defaultIvs(),
      moves: pokemon.learnableMoves.take(4).toList(),
    );

    _teams[idx] = team.copyWith(members: [...team.members, member]);
    await _persist();
    notifyListeners();
    return null;
  }

  Future<void> updateMember(String teamId, TeamPokemonModel updated) async {
    final idx = _teams.indexWhere((t) => t.id == teamId);
    if (idx < 0) return;
    final members = _teams[idx]
        .members
        .map((m) => m.slotId == updated.slotId ? updated : m)
        .toList();
    _teams[idx] = _teams[idx].copyWith(members: members);
    await _persist();
    notifyListeners();
  }

  Future<void> removeMember(String teamId, String slotId) async {
    final idx = _teams.indexWhere((t) => t.id == teamId);
    if (idx < 0) return;
    final members =
        _teams[idx].members.where((m) => m.slotId != slotId).toList();
    _teams[idx] = _teams[idx].copyWith(members: members);
    await _persist();
    notifyListeners();
  }

  Future<void> swapPositions(String teamId, int posA, int posB) async {
    final idx = _teams.indexWhere((t) => t.id == teamId);
    if (idx < 0 || posA == posB) return;
    final members = _teams[idx].members.map((m) {
      if (m.position == posA) return m.copyWith(position: posB);
      if (m.position == posB) return m.copyWith(position: posA);
      return m;
    }).toList();
    _teams[idx] = _teams[idx].copyWith(members: members);
    await _persist();
    notifyListeners();
  }

  Future<({TeamModel team, List<String> warnings})> importShowdown({
    required String name,
    required String text,
    required PokemonModel? Function(String slug) findPokemonBySlug,
  }) async {
    final parsed = ShowdownCodec.importTeam(
      rawText: text,
      findPokemonBySlug: findPokemonBySlug,
    );
    final team = TeamModel(
      id: _newId('team'),
      name: name.trim().isEmpty ? 'Đội nhập từ Showdown' : name.trim(),
      description: 'Nhập từ định dạng Pokémon Showdown',
      ruleset: 'level_50',
      isDefault: _teams.isEmpty,
      members: parsed.members,
      updatedAtIso: DateTime.now().toIso8601String(),
    );
    _teams.insert(0, team);
    await _persist();
    notifyListeners();
    return (team: team, warnings: parsed.warnings);
  }
}
