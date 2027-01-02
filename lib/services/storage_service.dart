import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Lưu trữ cục bộ bằng SharedPreferences cho session, teams, favorites, theme và cache API.
class StorageService {
  static const _keyThemeDark = 'pf_theme_dark';
  static const _keySessionUser = 'pf_session_user';
  static const _keyLocalUsers = 'pf_local_users';
  static const _keyFavorites = 'pf_favorites';
  static const _keyCachedPokemon = 'pf_cached_pokemon_v2';
  static const _keyClonedCount = 'pf_cloned_count';

  String _teamsKey(String userKey) => 'pf_teams_$userKey';
  String _profileOverrideKey(String userKey) => 'pf_profile_override_$userKey';

  Future<bool> loadIsDark() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyThemeDark) ?? false;
  }

  Future<void> saveIsDark(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyThemeDark, value);
  }

  Future<Map<String, dynamic>?> loadSessionUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySessionUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSessionUser(Map<String, dynamic>? userJson) async {
    final prefs = await SharedPreferences.getInstance();
    if (userJson == null) {
      await prefs.remove(_keySessionUser);
    } else {
      await prefs.setString(_keySessionUser, jsonEncode(userJson));
    }
  }

  Future<List<Map<String, dynamic>>> loadLocalUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyLocalUsers);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveLocalUsers(List<Map<String, dynamic>> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLocalUsers, jsonEncode(users));
  }

  Future<Map<String, dynamic>?> loadProfileOverride(String userKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileOverrideKey(userKey));
    if (raw == null || raw.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfileOverride(
    String userKey,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileOverrideKey(userKey), jsonEncode(data));
  }

  Future<List<Map<String, dynamic>>> loadTeams(String userKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_teamsKey(userKey));
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveTeams(
    String userKey,
    List<Map<String, dynamic>> teams,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_teamsKey(userKey), jsonEncode(teams));
  }

  Future<List<int>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_keyFavorites) ?? const [];
    return raw.map(int.tryParse).whereType<int>().toList();
  }

  Future<void> saveFavorites(List<int> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _keyFavorites,
      ids.map((e) => e.toString()).toList(),
    );
  }

  Future<List<Map<String, dynamic>>> loadCachedPokemon() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCachedPokemon);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedPokemon(List<Map<String, dynamic>> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCachedPokemon, jsonEncode(list));
  }

  Future<int> loadClonedCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyClonedCount) ?? 0;
  }

  Future<void> incrementClonedCount() async {
    final prefs = await SharedPreferences.getInstance();
    final next = (prefs.getInt(_keyClonedCount) ?? 0) + 1;
    await prefs.setInt(_keyClonedCount, next);
  }
}
