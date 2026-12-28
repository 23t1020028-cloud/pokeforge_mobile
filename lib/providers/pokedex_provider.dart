import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../data/seed_data.dart';
import '../models/database_models.dart';
import '../models/pokemon_model.dart';
import '../services/pokeapi_service.dart';
import '../services/storage_service.dart';

enum PokedexSort { dexAsc, nameAsc, bstDesc, speedDesc, attackDesc, spAtkDesc }

class PokedexProvider extends ChangeNotifier {
  final PokeApiService _api;
  final StorageService _storage;

  final Map<int, PokemonModel> _catalog = {};
  final Set<int> _favorites = {};

  String _searchQuery = '';
  String? _selectedType;
  String? _selectedGeneration;
  bool _onlyFavorites = false;
  bool _onlyLegendary = false;
  PokedexSort _sort = PokedexSort.dexAsc;

  bool _isSyncing = false;
  String? _syncMessage;
  int _nextOffset = 0;

  PokedexProvider(this._api, this._storage) {
    for (final p in SeedData.pokemon) {
      _catalog[p.id] = p;
    }
    _init();
  }

  List<PokemonModel> get allPokemon => _catalog.values.toList();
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

  MoveModel? moveBySlug(String slug) => SeedData.findMove(slug);
  NatureModel? natureBySlug(String slug) => SeedData.findNature(slug);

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

  /// Tải thêm lô Pokémon từ PokéAPI v2 và lưu cache vào SharedPreferences.
  Future<void> loadMoreFromPokeApi({int count = 12}) async {
    if (_isSyncing) return;
    _isSyncing = true;
    _syncMessage = 'Đang đồng bộ từ PokéAPI...';
    notifyListeners();
    try {
      final fetched = await _api.fetchBatch(offset: _nextOffset, limit: count);
      if (fetched.isNotEmpty) {
        for (final p in fetched) {
          if (!_catalog.containsKey(p.id)) {
            _catalog[p.id] = p;
          }
        }
        _nextOffset += count;
        await _persistCache();
        _syncMessage = 'Đã đồng bộ thêm ${fetched.length} Pokémon từ PokéAPI.';
      } else {
        _syncMessage = 'Không tải được dữ liệu (kiểm tra kết nối Internet).';
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Tìm trực tiếp 1 Pokémon trên PokéAPI khi chưa có trong catalog cục bộ.
  Future<PokemonModel?> fetchSingleFromPokeApi(String query) async {
    if (_isSyncing) return null;
    _isSyncing = true;
    _syncMessage = 'Đang tìm "$query" trên PokéAPI...';
    notifyListeners();
    try {
      final p = await _api.fetchPokemon(query);
      if (p != null) {
        _catalog[p.id] = p;
        await _persistCache();
        _syncMessage = 'Đã thêm ${p.displayName} (${p.dexLabel}) từ PokéAPI.';
      } else {
        _syncMessage = 'Không tìm thấy "$query" trên PokéAPI.';
      }
      return p;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _persistCache() async {
    final seedIds = SeedData.pokemon.map((e) => e.id).toSet();
    final extras = _catalog.values
        .where((p) => !seedIds.contains(p.id))
        .map((p) => p.toJson())
        .toList();
    await _storage.saveCachedPokemon(extras);
  }
}
