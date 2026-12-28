import '../core/constants.dart';

class Ruleset {
  final String key;
  final String label;
  final int maxLevel;
  final String note;

  const Ruleset({
    required this.key,
    required this.label,
    required this.maxLevel,
    required this.note,
  });

  static const Ruleset nationalDex = Ruleset(
    key: 'national_dex',
    label: 'National Dex (không giới hạn)',
    maxLevel: 100,
    note: 'Cho phép mọi Pokémon / Item, Level tối đa 100.',
  );

  static const Ruleset level50 = Ruleset(
    key: 'level_50',
    label: 'Doubles / Level 50 Cap',
    maxLevel: 50,
    note: 'Giới hạn Level tối đa 50 (phong cách Doubles / Champions).',
  );

  static const List<Ruleset> all = [nationalDex, level50];

  static Ruleset byKey(String key) =>
      all.firstWhere((r) => r.key == key, orElse: () => nationalDex);
}

class TeamPokemonModel {
  final String slotId;
  final int pokemonId;
  final int position; // 1..6
  final int level;
  final String nature;
  final String? ability;
  final String? item;
  final String? teraType;
  final Map<String, int> evs;
  final Map<String, int> ivs;
  final List<String> moves; // tối đa 4 move slug

  const TeamPokemonModel({
    required this.slotId,
    required this.pokemonId,
    required this.position,
    this.level = 50,
    this.nature = 'hardy',
    this.ability,
    this.item,
    this.teraType,
    required this.evs,
    required this.ivs,
    this.moves = const [],
  });

  static Map<String, int> defaultEvs() => {
        for (final k in AppConstants.statKeys) k: 0,
      };

  static Map<String, int> defaultIvs() => {
        for (final k in AppConstants.statKeys) k: AppConstants.maxIv,
      };

  int get evTotal => evs.values.fold(0, (a, b) => a + b);

  TeamPokemonModel copyWith({
    int? pokemonId,
    int? position,
    int? level,
    String? nature,
    String? ability,
    bool clearAbility = false,
    String? item,
    bool clearItem = false,
    String? teraType,
    Map<String, int>? evs,
    Map<String, int>? ivs,
    List<String>? moves,
  }) {
    return TeamPokemonModel(
      slotId: slotId,
      pokemonId: pokemonId ?? this.pokemonId,
      position: position ?? this.position,
      level: level ?? this.level,
      nature: nature ?? this.nature,
      ability: clearAbility ? null : (ability ?? this.ability),
      item: clearItem ? null : (item ?? this.item),
      teraType: teraType ?? this.teraType,
      evs: evs ?? Map<String, int>.from(this.evs),
      ivs: ivs ?? Map<String, int>.from(this.ivs),
      moves: moves ?? List<String>.from(this.moves),
    );
  }

  Map<String, dynamic> toJson() => {
        'slotId': slotId,
        'pokemonId': pokemonId,
        'position': position,
        'level': level,
        'nature': nature,
        'ability': ability,
        'item': item,
        'teraType': teraType,
        'evs': evs,
        'ivs': ivs,
        'moves': moves,
      };

  factory TeamPokemonModel.fromJson(Map<String, dynamic> json) =>
      TeamPokemonModel(
        slotId: json['slotId'].toString(),
        pokemonId: (json['pokemonId'] as num).toInt(),
        position: (json['position'] as num).toInt(),
        level: (json['level'] as num?)?.toInt() ?? 50,
        nature: (json['nature'] ?? 'hardy').toString(),
        ability: json['ability']?.toString(),
        item: json['item']?.toString(),
        teraType: json['teraType']?.toString(),
        evs: {
          ...defaultEvs(),
          ...(json['evs'] as Map? ?? {})
              .map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
        },
        ivs: {
          ...defaultIvs(),
          ...(json['ivs'] as Map? ?? {})
              .map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
        },
        moves: List<String>.from(json['moves'] ?? const []),
      );
}

class TeamModel {
  final String id;
  final String name;
  final String description;
  final String ruleset;
  final bool isDefault;
  final List<TeamPokemonModel> members;
  final String updatedAtIso;
  final String? sourceFeaturedId;

  const TeamModel({
    required this.id,
    required this.name,
    this.description = '',
    this.ruleset = 'level_50',
    this.isDefault = false,
    this.members = const [],
    required this.updatedAtIso,
    this.sourceFeaturedId,
  });

  List<TeamPokemonModel> get sortedMembers {
    final copy = List<TeamPokemonModel>.from(members);
    copy.sort((a, b) => a.position.compareTo(b.position));
    return copy;
  }

  TeamPokemonModel? memberAt(int pos) {
    for (final m in members) {
      if (m.position == pos) return m;
    }
    return null;
  }

  TeamModel copyWith({
    String? id,
    String? name,
    String? description,
    String? ruleset,
    bool? isDefault,
    List<TeamPokemonModel>? members,
    String? updatedAtIso,
    String? sourceFeaturedId,
  }) {
    return TeamModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      ruleset: ruleset ?? this.ruleset,
      isDefault: isDefault ?? this.isDefault,
      members: members ?? List<TeamPokemonModel>.from(this.members),
      updatedAtIso: updatedAtIso ?? DateTime.now().toIso8601String(),
      sourceFeaturedId: sourceFeaturedId ?? this.sourceFeaturedId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'ruleset': ruleset,
        'isDefault': isDefault,
        'members': members.map((m) => m.toJson()).toList(),
        'updatedAtIso': updatedAtIso,
        'sourceFeaturedId': sourceFeaturedId,
      };

  factory TeamModel.fromJson(Map<String, dynamic> json) => TeamModel(
        id: json['id'].toString(),
        name: json['name'].toString(),
        description: (json['description'] ?? '').toString(),
        ruleset: (json['ruleset'] ?? 'level_50').toString(),
        isDefault: json['isDefault'] == true,
        members: (json['members'] as List? ?? [])
            .map((e) => TeamPokemonModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        updatedAtIso:
            json['updatedAtIso']?.toString() ?? DateTime.now().toIso8601String(),
        sourceFeaturedId: json['sourceFeaturedId']?.toString(),
      );
}

/// Đội hình nổi bật kiểu pokechamp.gg/teams/doubles/featured/
class FeaturedTeamModel {
  final String id;
  final String title;
  final String author;
  final String format; // e.g. Doubles · Reg H, Champions Meta, Sun Room...
  final String archetype; // Balance | Rain | Sun | Trick Room | Hyper Offense
  final String rentalCode;
  final String eventTag;
  final double winRate;
  final String summary;
  final List<String> tags;
  final List<TeamPokemonModel> members;

  const FeaturedTeamModel({
    required this.id,
    required this.title,
    required this.author,
    required this.format,
    required this.archetype,
    required this.rentalCode,
    required this.eventTag,
    required this.winRate,
    required this.summary,
    required this.tags,
    required this.members,
  });
}
