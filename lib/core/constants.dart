import 'package:flutter/material.dart';

/// Hằng số chung cho toàn bộ ứng dụng PokéForge (chuyển từ app/constants.py).
class AppConstants {
  static const String appName = 'PokéForge';
  static const String serverApiBaseUrl = 'https://pokeforge-server.onrender.com/api/v1';
  static const String firebaseApiKey = 'AIzaSyARtwchKtyzEWbW7_Wh8HUpW3nxkZh1MjI';
  static const String firebaseAuthDomain = 'pokeforge-28d92.firebaseapp.com';
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  static const int maxEvPerStat = 252;
  static const int maxEvTotal = 510;
  static const int maxIv = 31;
  static const int evStep = 4;
  static const int maxTeamSize = 6;
  static const int maxMoves = 4;

  static const List<String> statKeys = [
    'hp',
    'attack',
    'defense',
    'special_attack',
    'special_defense',
    'speed',
  ];

  static const Map<String, String> statLabels = {
    'hp': 'HP',
    'attack': 'Attack',
    'defense': 'Defense',
    'special_attack': 'Sp. Atk',
    'special_defense': 'Sp. Def',
    'speed': 'Speed',
  };

  static const Map<String, String> statShort = {
    'hp': 'HP',
    'attack': 'Atk',
    'defense': 'Def',
    'special_attack': 'SpA',
    'special_defense': 'SpD',
    'speed': 'Spe',
  };

  static const List<String> damagingCategories = ['physical', 'special'];

  /// Màu sắc đặc trưng 18 hệ Pokémon (theo READ.md mục 3.2).
  static const Map<String, Color> typeColors = {
    'normal': Color(0xFFA8A77A),
    'fire': Color(0xFFEE8130),
    'water': Color(0xFF6390F0),
    'electric': Color(0xFFF7D02C),
    'grass': Color(0xFF7AC74C),
    'ice': Color(0xFF96D9D6),
    'fighting': Color(0xFFC22E28),
    'poison': Color(0xFFA33EA1),
    'ground': Color(0xFFE2BF65),
    'flying': Color(0xFFA98FF3),
    'psychic': Color(0xFFF95587),
    'bug': Color(0xFFA6B91A),
    'rock': Color(0xFFB6A136),
    'ghost': Color(0xFF735797),
    'dragon': Color(0xFF6F35FC),
    'dark': Color(0xFF705746),
    'steel': Color(0xFFB7B7CE),
    'fairy': Color(0xFFD685AD),
  };

  static List<String> get types => typeColors.keys.toList(growable: false);

  static Color typeColor(String type) =>
      typeColors[type.toLowerCase()] ?? const Color(0xFF64748B);

  static String titleCase(String slug) {
    if (slug.isEmpty) return '';
    return slug
        .split(RegExp(r'[-_\s]+'))
        .where((s) => s.isNotEmpty)
        .map((s) => s[0].toUpperCase() + s.substring(1).toLowerCase())
        .join(' ');
  }

  static String formatDexNumber(int id) => '#${id.toString().padLeft(4, '0')}';

  static String slugify(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r"[.'’:]"), '')
      .trim()
      .replaceAll(RegExp(r'\s+'), '-');

  static String pokemonSpriteUrl(int id) =>
      'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/$id.png';

  static String pokemonArtworkUrl(int id) =>
      'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/$id.png';

  static String itemSpriteUrl(String slug) =>
      'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/${slugify(slug)}.png';

  static Color statColor(int value) {
    if (value >= 120) return const Color(0xFF10B981);
    if (value >= 95) return const Color(0xFF22C55E);
    if (value >= 75) return const Color(0xFFEAB308);
    if (value >= 55) return const Color(0xFFF97316);
    return const Color(0xFFEF4444);
  }
}
