import '../core/constants.dart';

class MoveModel {
  final String name; // slug
  final String type;
  final String category; // physical | special | status
  final int? power;
  final int? accuracy;
  final int pp;
  final int priority;
  final String target;
  final String description;

  const MoveModel({
    required this.name,
    required this.type,
    required this.category,
    this.power,
    this.accuracy,
    this.pp = 15,
    this.priority = 0,
    this.target = '',
    this.description = '',
  });

  String get displayName => AppConstants.titleCase(name);

  bool get isDamaging =>
      AppConstants.damagingCategories.contains(category.toLowerCase()) &&
      (power ?? 0) > 0;

  bool isStabFor(Iterable<String> pokemonTypes, {String? teraType}) {
    if (!AppConstants.damagingCategories.contains(category.toLowerCase())) {
      return false;
    }
    final moveType = type.toLowerCase();
    if (teraType != null && teraType.toLowerCase() == moveType) return true;
    return pokemonTypes.any((t) => t.toLowerCase() == moveType);
  }

  int? effectivePowerFor(Iterable<String> pokemonTypes, {String? teraType}) {
    if (power == null) return null;
    if (!isStabFor(pokemonTypes, teraType: teraType)) return power;
    final hasBase = pokemonTypes.any((t) => t.toLowerCase() == type.toLowerCase());
    final hasTera = teraType != null && teraType.toLowerCase() == type.toLowerCase();
    final mult = (hasBase && hasTera) ? 2.0 : 1.5;
    return (power! * mult).round();
  }

  String get categoryLabel {
    switch (category.toLowerCase()) {
      case 'physical':
        return 'Physical';
      case 'special':
        return 'Special';
      default:
        return 'Status';
    }
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        'category': category,
        'power': power,
        'accuracy': accuracy,
        'pp': pp,
        'priority': priority,
        'target': target,
        'description': description,
      };

  factory MoveModel.fromJson(Map<String, dynamic> json) => MoveModel(
        name: json['name'].toString(),
        type: json['type'].toString(),
        category: json['category'].toString(),
        power: (json['power'] as num?)?.toInt(),
        accuracy: (json['accuracy'] as num?)?.toInt(),
        pp: (json['pp'] as num?)?.toInt() ?? 15,
        priority: (json['priority'] as num?)?.toInt() ?? 0,
        target: (json['target'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
      );
}

class HeldItemModel {
  final String name; // slug
  final String category;
  final String description;
  final String? imageUrl;

  const HeldItemModel({
    required this.name,
    required this.category,
    required this.description,
    this.imageUrl,
  });

  String get displayName => AppConstants.titleCase(name);
  String get spriteUrl =>
      (imageUrl != null && imageUrl!.isNotEmpty)
          ? imageUrl!
          : AppConstants.itemSpriteUrl(name);

  Map<String, dynamic> toJson() => {
        'name': name,
        'category': category,
        'description': description,
        'imageUrl': imageUrl,
      };

  factory HeldItemModel.fromJson(Map<String, dynamic> json) => HeldItemModel(
        name: json['name'].toString(),
        category: json['category'].toString(),
        description: (json['description'] ?? '').toString(),
        imageUrl: json['imageUrl']?.toString(),
      );
}

class AbilityModel {
  final String name; // slug
  final String description;
  final int? pokemonCount;

  const AbilityModel({
    required this.name,
    required this.description,
    this.pokemonCount,
  });

  String get displayName => AppConstants.titleCase(name);

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'pokemonCount': pokemonCount,
      };

  factory AbilityModel.fromJson(Map<String, dynamic> json) => AbilityModel(
        name: json['name'].toString(),
        description: (json['description'] ?? '').toString(),
        pokemonCount: (json['pokemonCount'] as num?)?.toInt(),
      );
}

class NatureModel {
  final String name;
  final String? increasedStat;
  final String? decreasedStat;

  const NatureModel({
    required this.name,
    this.increasedStat,
    this.decreasedStat,
  });

  String get displayName => AppConstants.titleCase(name);

  String get effectLabel {
    if (increasedStat == null || decreasedStat == null || increasedStat == decreasedStat) {
      return 'Trung tính';
    }
    return '+${AppConstants.statShort[increasedStat] ?? increasedStat} / -${AppConstants.statShort[decreasedStat] ?? decreasedStat}';
  }
}
