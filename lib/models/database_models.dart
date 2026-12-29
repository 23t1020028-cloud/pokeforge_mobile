import '../core/constants.dart';

class MoveModel {
  final String name; // slug
  final String type;
  final String category; // physical | special | status
  final int? power;
  final int? accuracy;
  final int pp;
  final int priority;
  final String description;

  const MoveModel({
    required this.name,
    required this.type,
    required this.category,
    this.power,
    this.accuracy,
    this.pp = 15,
    this.priority = 0,
    this.description = '',
  });

  String get displayName => AppConstants.titleCase(name);

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        'category': category,
        'power': power,
        'accuracy': accuracy,
        'pp': pp,
        'priority': priority,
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

  const AbilityModel({required this.name, required this.description});

  String get displayName => AppConstants.titleCase(name);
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
