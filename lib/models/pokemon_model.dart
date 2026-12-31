import '../core/constants.dart';

class PokemonAbilitySlot {
  final String name;
  final bool isHidden;

  const PokemonAbilitySlot({required this.name, this.isHidden = false});

  String get displayName => AppConstants.titleCase(name);

  Map<String, dynamic> toJson() => {'name': name, 'isHidden': isHidden};

  factory PokemonAbilitySlot.fromJson(Map<String, dynamic> json) =>
      PokemonAbilitySlot(
        name: json['name'].toString(),
        isHidden: json['isHidden'] == true,
      );
}

class EvolutionNode {
  final int id;
  final String name;
  final String condition;
  final List<EvolutionNode> children;

  const EvolutionNode({
    required this.id,
    required this.name,
    this.condition = '',
    this.children = const [],
  });

  String get displayName => AppConstants.titleCase(name);
  String get spriteUrl => AppConstants.pokemonSpriteUrl(id);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'condition': condition,
        'children': children.map((c) => c.toJson()).toList(),
      };

  factory EvolutionNode.fromJson(Map<String, dynamic> json) => EvolutionNode(
        id: (json['id'] as num).toInt(),
        name: json['name'].toString(),
        condition: (json['condition'] ?? '').toString(),
        children: (json['children'] as List? ?? [])
            .map((e) => EvolutionNode.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class PokemonMoveEntry {
  final String slug;
  final String learnMethod; // level-up | machine | tutor | egg | other
  final int level;

  const PokemonMoveEntry({
    required this.slug,
    this.learnMethod = 'other',
    this.level = 0,
  });

  String get displayName => AppConstants.titleCase(slug);

  String get methodBadge {
    switch (learnMethod) {
      case 'level-up':
        return level > 0 ? 'Lv.$level' : 'Lv.1';
      case 'machine':
        return 'TM';
      case 'tutor':
        return 'Tutor';
      case 'egg':
        return 'Egg';
      default:
        return '';
    }
  }

  Map<String, dynamic> toJson() => {
        'slug': slug,
        'learnMethod': learnMethod,
        'level': level,
      };

  factory PokemonMoveEntry.fromJson(Map<String, dynamic> json) =>
      PokemonMoveEntry(
        slug: json['slug'].toString(),
        learnMethod: (json['learnMethod'] ?? 'other').toString(),
        level: (json['level'] as num?)?.toInt() ?? 0,
      );
}

class PokemonModel {
  final int id;
  final int? nationalId;
  final String name;
  final List<String> types;
  final Map<String, int> baseStats;
  final List<PokemonAbilitySlot> abilities;
  final List<String> learnableMoves; // slug của move
  final List<PokemonMoveEntry> moveEntries;
  final int height; // decimetres
  final int weight; // hectograms
  final String generation;
  final String genus;
  final String description;
  final bool isLegendary;
  final bool isMythical;
  final bool isBaby;
  final String? spriteUrl;
  final String? artworkUrl;
  final EvolutionNode? evolution;

  const PokemonModel({
    required this.id,
    this.nationalId,
    required this.name,
    required this.types,
    required this.baseStats,
    required this.abilities,
    required this.learnableMoves,
    this.moveEntries = const [],
    this.height = 10,
    this.weight = 100,
    this.generation = 'generation-i',
    this.genus = '',
    this.description = '',
    this.isLegendary = false,
    this.isMythical = false,
    this.isBaby = false,
    this.spriteUrl,
    this.artworkUrl,
    this.evolution,
  });

  int get effectiveNationalId => nationalId ?? id;
  String get displayName => AppConstants.titleCase(name);
  String get dexLabel => AppConstants.formatDexNumber(effectiveNationalId);
  String get effectiveSprite =>
      spriteUrl ?? AppConstants.pokemonSpriteUrl(effectiveNationalId);
  String get effectiveArtwork =>
      artworkUrl ?? AppConstants.pokemonArtworkUrl(effectiveNationalId);

  int get baseStatTotal =>
      baseStats.values.fold(0, (sum, value) => sum + value);

  String get generationLabel {
    if (generation.isEmpty) return '';
    return generation
        .replaceFirst('generation-', 'Gen ')
        .toUpperCase()
        .replaceFirst('GEN ', 'Gen ');
  }

  double get heightMeters => height / 10.0;
  double get weightKg => weight / 10.0;

  PokemonMoveEntry? moveEntryFor(String slug) {
    final target = AppConstants.slugify(slug);
    for (final e in moveEntries) {
      if (e.slug == target) return e;
    }
    return null;
  }

  PokemonModel copyWith({
    List<String>? learnableMoves,
    List<PokemonMoveEntry>? moveEntries,
  }) {
    return PokemonModel(
      id: id,
      nationalId: nationalId,
      name: name,
      types: types,
      baseStats: baseStats,
      abilities: abilities,
      learnableMoves: learnableMoves ?? this.learnableMoves,
      moveEntries: moveEntries ?? this.moveEntries,
      height: height,
      weight: weight,
      generation: generation,
      genus: genus,
      description: description,
      isLegendary: isLegendary,
      isMythical: isMythical,
      isBaby: isBaby,
      spriteUrl: spriteUrl,
      artworkUrl: artworkUrl,
      evolution: evolution,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nationalId': nationalId,
        'name': name,
        'types': types,
        'baseStats': baseStats,
        'abilities': abilities.map((a) => a.toJson()).toList(),
        'learnableMoves': learnableMoves,
        'moveEntries': moveEntries.map((m) => m.toJson()).toList(),
        'height': height,
        'weight': weight,
        'generation': generation,
        'genus': genus,
        'description': description,
        'isLegendary': isLegendary,
        'isMythical': isMythical,
        'isBaby': isBaby,
        'spriteUrl': spriteUrl,
        'artworkUrl': artworkUrl,
        'evolution': evolution?.toJson(),
      };

  factory PokemonModel.fromJson(Map<String, dynamic> json) => PokemonModel(
        id: (json['id'] as num).toInt(),
        nationalId: (json['nationalId'] as num?)?.toInt(),
        name: json['name'].toString(),
        types: List<String>.from(json['types'] ?? const []),
        baseStats: (json['baseStats'] as Map? ?? {})
            .map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
        abilities: (json['abilities'] as List? ?? [])
            .map((e) =>
                PokemonAbilitySlot.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        learnableMoves: List<String>.from(json['learnableMoves'] ?? const []),
        moveEntries: (json['moveEntries'] as List? ?? [])
            .map((e) =>
                PokemonMoveEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        height: (json['height'] as num?)?.toInt() ?? 10,
        weight: (json['weight'] as num?)?.toInt() ?? 100,
        generation: (json['generation'] ?? 'generation-i').toString(),
        genus: (json['genus'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        isLegendary: json['isLegendary'] == true,
        isMythical: json['isMythical'] == true,
        isBaby: json['isBaby'] == true,
        spriteUrl: json['spriteUrl']?.toString(),
        artworkUrl: json['artworkUrl']?.toString(),
        evolution: json['evolution'] is Map
            ? EvolutionNode.fromJson(
                Map<String, dynamic>.from(json['evolution']))
            : null,
      );
}
