import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../core/natures.dart';
import '../models/database_models.dart';
import '../models/pokemon_model.dart';
import '../models/team_model.dart';
import '../services/pokeforge_api_service.dart';
import '../services/storage_service.dart';

enum PokedexSort { dexAsc, nameAsc, bstDesc, speedDesc, attackDesc, spAtkDesc }

class PokedexProvider extends ChangeNotifier {
  final PokeforgeApiService _serverApi;
  final StorageService _storage;

  final Map<int, PokemonModel> _catalog = {};
  final Set<int> _favorites = {};
  final Set<int> _loadingMoveIds = {};
  final Map<int, Future<PokemonModel>> _pendingLearnsetLoads = {};

  List<MoveModel> _moves = [];
  List<HeldItemModel> _items = [];
  List<AbilityModel> _abilities = [];
  List<FeaturedTeamModel> _featuredTeams = [];
  bool _connectedToServer = false;

  String _searchQuery = '';
  String? _selectedType;
  String? _selectedGeneration;
  bool _onlyFavorites = false;
  bool _onlyLegendary = false;
  PokedexSort _sort = PokedexSort.dexAsc;

  bool _isSyncing = false;
  String? _syncMessage;

  PokedexProvider(this._storage, {PokeforgeApiService? serverApi})
      : _serverApi = serverApi ?? PokeforgeApiService() {
    _init();
  }

  List<PokemonModel> get allPokemon => _catalog.values.toList();
  List<MoveModel> get moves => _moves;
  List<HeldItemModel> get items => _items;
  List<AbilityModel> get abilities => _abilities;
  List<FeaturedTeamModel> get featuredTeams => _featuredTeams;
  bool get connectedToServer => _connectedToServer;
  Set<int> get favorites => _favorites;
  String get searchQuery => _searchQuery;
  String? get selectedType => _selectedType;
  String? get selectedGeneration => _selectedGeneration;
  bool get onlyFavorites => _onlyFavorites;
  bool get onlyLegendary => _onlyLegendary;
  PokedexSort get sort => _sort;
  bool get isSyncing => _isSyncing;
  String? get syncMessage => _syncMessage;
  int get totalCount => _catalog.length;

  List<String> get availableGenerations {
    final set = _catalog.values.map((p) => p.generation).toSet().toList()..sort();
    return set;
  }

  PokemonModel? byId(int id) => _catalog[id];

  PokemonModel? bySlug(String slug) {
    final target = AppConstants.slugify(slug);
    for (final p in _catalog.values) {
      if (p.name == target) return p;
    }
    return null;
  }

  MoveModel? moveBySlug(String slug) {
    final target = AppConstants.slugify(slug);
    for (final m in _moves) {
      if (m.name == target) return m;
    }
    return null;
  }

  AbilityModel? abilityBySlug(String slug) {
    final target = AppConstants.slugify(slug);
    for (final a in _abilities) {
      if (a.name == target) return a;
    }
    return null;
  }

  HeldItemModel? itemBySlug(String slug) {
    final target = AppConstants.slugify(slug);
    for (final i in _items) {
      if (i.name == target) return i;
    }
    return null;
  }

  NatureModel? natureBySlug(String slug) => NaturesData.find(slug);

  bool isFavorite(int id) => _favorites.contains(id);

  bool isLoadingMovesFor(int pokemonId) => _loadingMoveIds.contains(pokemonId);

  /// Danh sách tất cả Pokémon sở hữu một Ability (cả Normal lẫn Hidden).
  List<PokemonModel> pokemonWithAbility(String abilitySlug) {
    final target = AppConstants.slugify(abilitySlug);
    final list = _catalog.values
        .where((p) => p.abilities.any((a) => AppConstants.slugify(a.name) == target))
        .toList()
      ..sort((a, b) => a.effectiveNationalId.compareTo(b.effectiveNationalId));
    return list;
  }

  /// Đảm bảo Pokémon đã có danh sách chiêu thức học được (`learnableMoves` & `moveEntries`).
  /// Tự động tải từ PokéAPI và ghép với kho chiêu thức trên `pokeforge_server`,
  /// hoặc fallback thông minh theo hệ của Pokémon nếu đang offline.
  Future<PokemonModel> ensureMovesForPokemon(PokemonModel pokemon) {
    final current = _catalog[pokemon.id] ?? pokemon;
    if (current.learnableMoves.isNotEmpty && current.moveEntries.isNotEmpty) {
      return Future.value(current);
    }
    final inFlight = _pendingLearnsetLoads[pokemon.id];
    if (inFlight != null) return inFlight;

    final future = _loadMovesForPokemon(current);
    _pendingLearnsetLoads[pokemon.id] = future;
    return future.whenComplete(() {
      _pendingLearnsetLoads.remove(pokemon.id);
    });
  }

  Future<PokemonModel> _loadMovesForPokemon(PokemonModel current) async {
    _loadingMoveIds.add(current.id);
    notifyListeners();
    try {
      var entries = await _serverApi.fetchPokemonLearnset(current);

      // Nếu đã có learnableMoves sẵn (vd từ test/cache cũ) nhưng chưa có moveEntries:
      if (entries.isEmpty && current.learnableMoves.isNotEmpty) {
        entries = current.learnableMoves
            .map((s) => PokemonMoveEntry(slug: AppConstants.slugify(s)))
            .toList();
      }

      // Fallback offline: lọc các kỹ năng cùng hệ (STAB) + phổ biến từ kho _moves
      if (entries.isEmpty && _moves.isNotEmpty) {
        final stabTypes = {...current.types.map((t) => t.toLowerCase()), 'normal'};
        final fallback = _moves
            .where((m) => stabTypes.contains(m.type.toLowerCase()))
            .take(36)
            .map((m) => PokemonMoveEntry(slug: m.name, learnMethod: 'machine'))
            .toList();
        entries = fallback;
      }

      if (entries.isEmpty) return current;

      final slugs = <String>[];
      final seen = <String>{};
      final dedupedEntries = <PokemonMoveEntry>[];
      for (final e in entries) {
        if (seen.add(e.slug)) {
          slugs.add(e.slug);
          dedupedEntries.add(e);
        }
      }

      final updated = current.copyWith(
        learnableMoves: slugs,
        moveEntries: dedupedEntries,
      );
      _catalog[current.id] = updated;
      _storage.saveCachedPokemon(
        _catalog.values.map((p) => p.toJson()).toList(),
      );
      return updated;
    } finally {
      _loadingMoveIds.remove(current.id);
      notifyListeners();
    }
  }

  /// Gợi ý nhanh tối đa 4 kỹ năng chiến đấu tối ưu cho Pokémon (ưu tiên STAB theo chỉ số Atk/SpA cao hơn + chiêu bổ trợ/coverage).
  List<String> suggestMovesFor(PokemonModel pokemon) {
    final pool = pokemon.learnableMoves.isNotEmpty
        ? pokemon.learnableMoves
        : _moves.map((m) => m.name).toList();
    if (pool.isEmpty) return const [];

    final atk = pokemon.baseStats['attack'] ?? 80;
    final spa = pokemon.baseStats['special_attack'] ?? 80;
    final preferredCat = (atk - spa).abs() <= 12
        ? null
        : (atk > spa ? 'physical' : 'special');

    final scored = <({String slug, double score, String type, String cat})>[];
    for (final slug in pool) {
      final mv = moveBySlug(slug);
      if (mv == null) continue;
      var score = 0.0;
      if (mv.category == 'status') {
        if (const {
          'protect',
          'detect',
          'tailwind',
          'trick-room',
          'parting-shot',
          'swords-dance',
          'nasty-plot',
          'calm-mind',
          'dragon-dance',
          'spore',
          'will-o-wisp',
          'thunder-wave',
          'recover',
          'roost',
        }.contains(mv.name)) {
          score = 88;
        } else {
          score = 35;
        }
      } else {
        final pow = (mv.power ?? 50).toDouble();
        final acc = ((mv.accuracy ?? 100).clamp(50, 100)) / 100.0;
        score = pow * acc;
        if (mv.isStabFor(pokemon.types)) score *= 1.35;
        if (preferredCat != null && mv.category == preferredCat) {
          score *= 1.22;
        } else if (preferredCat != null && mv.category != preferredCat) {
          score *= 0.72;
        }
        if (mv.priority > 0) score += 22;
      }
      scored.add((slug: slug, score: score, type: mv.type, cat: mv.category));
    }

    if (scored.isEmpty) return pool.take(4).toList();
    scored.sort((a, b) => b.score.compareTo(a.score));

    final chosen = <String>[];
    final usedTypes = <String>{};
    var hasStatus = false;

    // Ưu tiên chọn đa dạng hệ STAB + coverage + tối đa 1 status bảo kê/setup
    for (final item in scored) {
      if (chosen.length >= 4) break;
      if (item.cat == 'status') {
        if (hasStatus) continue;
        hasStatus = true;
        chosen.add(item.slug);
      } else if (!usedTypes.contains(item.type)) {
        usedTypes.add(item.type);
        chosen.add(item.slug);
      }
    }
    for (final item in scored) {
      if (chosen.length >= 4) break;
      if (!chosen.contains(item.slug)) chosen.add(item.slug);
    }
    return chosen;
  }

  List<PokemonModel> get filteredPokemon {
    final q = _searchQuery.trim().toLowerCase();
    var list = _catalog.values.where((p) {
      if (_onlyFavorites && !_favorites.contains(p.id)) return false;
      if (_onlyLegendary && !p.isLegendary && !p.isMythical) return false;
      if (_selectedType != null && !p.types.contains(_selectedType)) return false;
      if (_selectedGeneration != null && p.generation != _selectedGeneration) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchName = p.name.contains(AppConstants.slugify(q)) ||
            p.displayName.toLowerCase().contains(q);
        final matchId = p.id.toString() == q || p.dexLabel.contains(q);
        final matchAbility = p.abilities.any(
          (a) => a.name.contains(AppConstants.slugify(q)),
        );
        if (!matchName && !matchId && !matchAbility) return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case PokedexSort.dexAsc:
        list.sort((a, b) => a.id.compareTo(b.id));
        break;
      case PokedexSort.nameAsc:
        list.sort((a, b) => a.name.compareTo(b.name));
        break;
      case PokedexSort.bstDesc:
        list.sort((a, b) => b.baseStatTotal.compareTo(a.baseStatTotal));
        break;
      case PokedexSort.speedDesc:
        list.sort(
          (a, b) =>
              (b.baseStats['speed'] ?? 0).compareTo(a.baseStats['speed'] ?? 0),
        );
        break;
      case PokedexSort.attackDesc:
        list.sort(
          (a, b) => (b.baseStats['attack'] ?? 0)
              .compareTo(a.baseStats['attack'] ?? 0),
        );
        break;
      case PokedexSort.spAtkDesc:
        list.sort(
          (a, b) => (b.baseStats['special_attack'] ?? 0)
              .compareTo(a.baseStats['special_attack'] ?? 0),
        );
        break;
    }
    return list;
  }

  Future<void> _init() async {
    final favs = await _storage.loadFavorites();
    _favorites
      ..clear()
      ..addAll(favs);

    final cached = await _storage.loadCachedPokemon();
    for (final json in cached) {
      try {
        final p = PokemonModel.fromJson(json);
        _catalog[p.id] = p;
      } catch (_) {}
    }
    notifyListeners();

    await syncFromServer();
  }

  /// Đồng bộ toàn bộ Pokémon, Moves, Items, Abilities và Featured Teams từ `pokeforge_server`.
  Future<void> syncFromServer() async {
    if (_isSyncing) return;
    _isSyncing = true;
    _syncMessage = 'Đang tải dữ liệu từ pokeforge_server...';
    notifyListeners();
    try {
      final results = await Future.wait([
        _serverApi.fetchAllPokemon(),
        _serverApi.fetchAllMoves(),
        _serverApi.fetchAllItems(),
        _serverApi.fetchAllAbilities(),
      ]);

      final serverPokemon = results[0] as List<PokemonModel>;
      final serverMoves = results[1] as List<MoveModel>;
      final serverItems = results[2] as List<HeldItemModel>;
      final serverAbilities = results[3] as List<AbilityModel>;

      if (serverPokemon.isNotEmpty) {
        final previousMoves = <int, ({List<String> slugs, List<PokemonMoveEntry> entries})>{
          for (final entry in _catalog.entries)
            if (entry.value.learnableMoves.isNotEmpty)
              entry.key: (
                slugs: entry.value.learnableMoves,
                entries: entry.value.moveEntries,
              ),
        };
        _catalog.clear();
        for (final p in serverPokemon) {
          final cachedMoves = previousMoves[p.id];
          _catalog[p.id] = (cachedMoves != null && p.learnableMoves.isEmpty)
              ? p.copyWith(
                  learnableMoves: cachedMoves.slugs,
                  moveEntries: cachedMoves.entries,
                )
              : p;
        }
        _connectedToServer = true;
      }
      if (serverMoves.isNotEmpty) _moves = serverMoves;
      if (serverItems.isNotEmpty) _items = serverItems;
      if (serverAbilities.isNotEmpty) _abilities = serverAbilities;

      if (serverPokemon.isNotEmpty) {
        final serverTeams = await _serverApi.fetchFeaturedTeams(
          catalog: serverPokemon,
          items: _items,
        );
        _featuredTeams = serverTeams;
        await _storage.saveCachedPokemon(
          serverPokemon.map((p) => p.toJson()).toList(),
        );
        _syncMessage =
            'Đã đồng bộ ${serverPokemon.length} Pokémon, ${_moves.length} Moves, ${_items.length} Items, ${_featuredTeams.length} Featured Teams.';
      } else {
        _connectedToServer = false;
        _syncMessage = 'Không kết nối được tới pokeforge_server.';
      }
    } catch (_) {
      _connectedToServer = false;
      _syncMessage = 'Không kết nối được tới pokeforge_server.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Tìm trực tiếp 1 Pokémon từ `pokeforge_server`.
  Future<PokemonModel?> fetchSingleFromServer(String query) async {
    if (_isSyncing) return null;
    _isSyncing = true;
    _syncMessage = 'Đang tìm "$query" trên server...';
    notifyListeners();
    try {
      final p = await _serverApi.fetchPokemonByQuery(query);
      if (p != null) {
        _catalog[p.id] = p;
        _syncMessage = 'Đã tải ${p.displayName} từ server.';
      } else {
        _syncMessage = 'Không tìm thấy "$query" trên server.';
      }
      return p;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> toggleFavorite(int id) async {
    if (_favorites.contains(id)) {
      _favorites.remove(id);
    } else {
      _favorites.add(id);
    }
    notifyListeners();
    await _storage.saveFavorites(_favorites.toList());
  }

  void setSearch(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setType(String? type) {
    _selectedType = type;
    notifyListeners();
  }

  void setGeneration(String? gen) {
    _selectedGeneration = gen;
    notifyListeners();
  }

  void setOnlyFavorites(bool value) {
    _onlyFavorites = value;
    notifyListeners();
  }

  void setOnlyLegendary(bool value) {
    _onlyLegendary = value;
    notifyListeners();
  }

  void setSort(PokedexSort sort) {
    _sort = sort;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedType = null;
    _selectedGeneration = null;
    _onlyFavorites = false;
    _onlyLegendary = false;
    _sort = PokedexSort.dexAsc;
    notifyListeners();
  }
}
