import '../models/database_models.dart';

/// 25 Nature cố định của hệ thống Pokémon (dùng khi server `/natures` chưa có dữ liệu).
class NaturesData {
  static const List<NatureModel> all = [
    NatureModel(name: 'hardy'),
    NatureModel(name: 'lonely', increasedStat: 'attack', decreasedStat: 'defense'),
    NatureModel(name: 'brave', increasedStat: 'attack', decreasedStat: 'speed'),
    NatureModel(name: 'adamant', increasedStat: 'attack', decreasedStat: 'special_attack'),
    NatureModel(name: 'naughty', increasedStat: 'attack', decreasedStat: 'special_defense'),
    NatureModel(name: 'bold', increasedStat: 'defense', decreasedStat: 'attack'),
    NatureModel(name: 'docile'),
    NatureModel(name: 'relaxed', increasedStat: 'defense', decreasedStat: 'speed'),
    NatureModel(name: 'impish', increasedStat: 'defense', decreasedStat: 'special_attack'),
    NatureModel(name: 'lax', increasedStat: 'defense', decreasedStat: 'special_defense'),
    NatureModel(name: 'timid', increasedStat: 'speed', decreasedStat: 'attack'),
    NatureModel(name: 'hasty', increasedStat: 'speed', decreasedStat: 'defense'),
    NatureModel(name: 'serious'),
    NatureModel(name: 'jolly', increasedStat: 'speed', decreasedStat: 'special_attack'),
    NatureModel(name: 'naive', increasedStat: 'speed', decreasedStat: 'special_defense'),
    NatureModel(name: 'modest', increasedStat: 'special_attack', decreasedStat: 'attack'),
    NatureModel(name: 'mild', increasedStat: 'special_attack', decreasedStat: 'defense'),
    NatureModel(name: 'quiet', increasedStat: 'special_attack', decreasedStat: 'speed'),
    NatureModel(name: 'bashful'),
    NatureModel(name: 'rash', increasedStat: 'special_attack', decreasedStat: 'special_defense'),
    NatureModel(name: 'calm', increasedStat: 'special_defense', decreasedStat: 'attack'),
    NatureModel(name: 'gentle', increasedStat: 'special_defense', decreasedStat: 'defense'),
    NatureModel(name: 'sassy', increasedStat: 'special_defense', decreasedStat: 'speed'),
    NatureModel(name: 'careful', increasedStat: 'special_defense', decreasedStat: 'special_attack'),
    NatureModel(name: 'quirky'),
  ];

  static NatureModel? find(String slug) {
    final target = slug.trim().toLowerCase();
    for (final n in all) {
      if (n.name == target) return n;
    }
    return null;
  }
}
