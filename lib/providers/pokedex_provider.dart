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
        _catalog.clear();
        for (final p in serverPokemon) {
          _catalog[p.id] = p;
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
