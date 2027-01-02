import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokeforge_mobile/core/natures.dart';
import 'package:pokeforge_mobile/models/database_models.dart';
import 'package:pokeforge_mobile/models/pokemon_model.dart';
import 'package:pokeforge_mobile/models/team_model.dart';
import 'package:pokeforge_mobile/models/user_model.dart';
import 'package:pokeforge_mobile/services/showdown_codec.dart';
import 'package:pokeforge_mobile/services/stat_calculator.dart';
import 'package:pokeforge_mobile/services/team_analyzer.dart';
import 'package:pokeforge_mobile/services/type_calculator.dart';
import 'package:pokeforge_mobile/widgets/skill_widgets.dart';

void main() {
  final sampleCatalog = [
    const PokemonModel(
      id: 445,
      name: 'garchomp',
      types: ['dragon', 'ground'],
      baseStats: {
        'hp': 108,
        'attack': 130,
        'defense': 95,
        'special_attack': 80,
        'special_defense': 85,
        'speed': 102,
      },
      abilities: [PokemonAbilitySlot(name: 'rough-skin', isHidden: true)],
      learnableMoves: ['earthquake', 'dragon-claw'],
    ),
    const PokemonModel(
      id: 727,
      name: 'incineroar',
      types: ['fire', 'dark'],
      baseStats: {
        'hp': 95,
        'attack': 115,
        'defense': 90,
        'special_attack': 80,
        'special_defense': 90,
        'speed': 60,
      },
      abilities: [PokemonAbilitySlot(name: 'intimidate', isHidden: true)],
      learnableMoves: ['fake-out', 'flare-blitz', 'knock-off', 'parting-shot'],
    ),
    const PokemonModel(
      id: 1000,
      name: 'gholdengo',
      types: ['steel', 'ghost'],
      baseStats: {
        'hp': 87,
        'attack': 60,
        'defense': 95,
        'special_attack': 133,
        'special_defense': 91,
        'speed': 84,
      },
      abilities: [PokemonAbilitySlot(name: 'good-as-gold')],
      learnableMoves: ['make-it-rain', 'shadow-ball', 'thunderbolt', 'flash-cannon'],
    ),
  ];

  final sampleMoves = {
    'fake-out': const MoveModel(name: 'fake-out', type: 'normal', category: 'physical', power: 40),
    'flare-blitz': const MoveModel(name: 'flare-blitz', type: 'fire', category: 'physical', power: 120),
    'knock-off': const MoveModel(name: 'knock-off', type: 'dark', category: 'physical', power: 65),
    'parting-shot': const MoveModel(name: 'parting-shot', type: 'dark', category: 'status'),
    'make-it-rain': const MoveModel(name: 'make-it-rain', type: 'steel', category: 'special', power: 120),
    'shadow-ball': const MoveModel(name: 'shadow-ball', type: 'ghost', category: 'special', power: 80),
    'thunderbolt': const MoveModel(name: 'thunderbolt', type: 'electric', category: 'special', power: 90),
    'flash-cannon': const MoveModel(name: 'flash-cannon', type: 'steel', category: 'special', power: 80),
  };

  group('StatCalculator', () {
    test('calculates standard Lv.50 Garchomp stats accurately', () {
      final garchomp = sampleCatalog.firstWhere((p) => p.id == 445);
      final jolly = NaturesData.find('jolly');
      final stats = StatCalculator.calculateStats(
        baseStats: garchomp.baseStats,
        level: 50,
        evs: {'hp': 4, 'attack': 252, 'defense': 0, 'special_attack': 0, 'special_defense': 0, 'speed': 252},
        ivs: TeamPokemonModel.defaultIvs(),
        nature: jolly,
      );
      expect(stats['hp'], 184);
      expect(stats['attack'], 182);
      expect(stats['speed'], 169);
    });

    test('always returns 1 HP for Shedinja (base HP = 1)', () {
      expect(StatCalculator.calcHp(1, 31, 252, 50), 1);
    });

    test('rejects EV total over 510', () {
      expect(
        () => StatCalculator.validateEvs({
          'hp': 252,
          'attack': 252,
          'defense': 12,
          'special_attack': 0,
          'special_defense': 0,
          'speed': 0,
        }),
        throwsArgumentError,
      );
    });

    test('caps remaining EV for stat cleanly on step 4', () {
      final maxAllowed = StatCalculator.maxAllowedEvForStat({
        'hp': 252,
        'attack': 252,
        'defense': 0,
        'special_attack': 0,
        'special_defense': 0,
        'speed': 0,
      }, 'speed');
      expect(maxAllowed, 4);
    });
  });

  group('TypeCalculator', () {
    test('calculates 4x Ice weakness for Garchomp (Dragon/Ground)', () {
      final profile = TypeCalculator.defensiveProfile(['dragon', 'ground']);
      final cls = TypeCalculator.classify(profile);
      expect(cls.doubleWeaknesses, contains('ice'));
      expect(cls.immunities, contains('electric'));
    });

    test('calculates Incineroar (Fire/Dark) weaknesses & immunities', () {
      final cls = TypeCalculator.classify(
        TypeCalculator.defensiveProfile(['fire', 'dark']),
      );
      expect(cls.weaknesses, containsAll(['water', 'fighting', 'ground', 'rock']));
      expect(cls.immunities, contains('psychic'));
    });
  });

  group('TeamAnalyzer & ShowdownCodec', () {
    test('detects defensive warnings and exports/imports Showdown paste', () {
      final members = [
        const TeamPokemonModel(
          slotId: '1',
          pokemonId: 727,
          position: 1,
          level: 50,
          nature: 'careful',
          ability: 'intimidate',
          item: 'sitrus-berry',
          evs: {'hp': 244, 'attack': 4, 'defense': 100, 'special_attack': 0, 'special_defense': 156, 'speed': 4},
          ivs: {'hp': 31, 'attack': 31, 'defense': 31, 'special_attack': 31, 'special_defense': 31, 'speed': 31},
          moves: ['fake-out', 'flare-blitz', 'knock-off', 'parting-shot'],
        ),
        const TeamPokemonModel(
          slotId: '2',
          pokemonId: 1000,
          position: 2,
          level: 50,
          nature: 'modest',
          ability: 'good-as-gold',
          item: 'choice-specs',
          evs: {'hp': 100, 'attack': 0, 'defense': 4, 'special_attack': 196, 'special_defense': 4, 'speed': 204},
          ivs: {'hp': 31, 'attack': 0, 'defense': 31, 'special_attack': 31, 'special_defense': 31, 'speed': 31},
          moves: ['make-it-rain', 'shadow-ball', 'thunderbolt', 'flash-cannon'],
        ),
      ];

      final analysis = TeamAnalyzer.analyze(
        members: members,
        resolvePokemon: (id) => sampleCatalog.where((p) => p.id == id).firstOrNull,
        resolveMove: (slug) => sampleMoves[slug],
        resolveNature: NaturesData.find,
        candidates: sampleCatalog,
      );
      expect(analysis.size, 2);
      expect(analysis.coveredTypes, isNotEmpty);

      final paste = ShowdownCodec.exportTeam(
        members: members,
        resolvePokemon: (id) => sampleCatalog.where((p) => p.id == id).firstOrNull,
      );
      expect(paste, contains('Incineroar @ Sitrus Berry'));
      expect(paste, contains('Make It Rain'));

      final reimported = ShowdownCodec.importTeam(
        rawText: paste,
        findPokemonBySlug: (slug) => sampleCatalog.where((p) => p.name == slug).firstOrNull,
      );
      expect(reimported.warnings, isEmpty);
      expect(reimported.members.length, 2);
      expect(reimported.members.first.evs['hp'], 244);
    });
  });

  group('UserModel server parsing', () {
    test('parses pokeforge_server user response correctly', () {
      final user = UserModel.fromServerJson({
        'id': 7,
        'firebase_uid': 'uid_abc123',
        'email': 'trainer@pokeforge.app',
        'display_name': 'Red Ketchum',
        'avatar_url': 'https://example.com/red.png',
        'role': 'user',
        'is_active': true,
      }, idToken: 'fb_token');
      expect(user.fullName, 'Red Ketchum');
      expect(user.initials, 'RK');
      expect(user.idToken, 'fb_token');
      expect(user.firebaseUid, 'uid_abc123');
    });
  });

  group('Pokemon Skills (Moves & Abilities)', () {
    test('calculates STAB and Tera double-STAB effective power', () {
      const flareBlitz = MoveModel(
        name: 'flare-blitz',
        type: 'fire',
        category: 'physical',
        power: 120,
        accuracy: 100,
        pp: 15,
        target: 'Single',
      );
      expect(flareBlitz.isStabFor(['fire', 'dark']), isTrue);
      expect(flareBlitz.effectivePowerFor(['fire', 'dark']), 180);
      expect(
        flareBlitz.effectivePowerFor(['fire', 'dark'], teraType: 'fire'),
        240,
      );
      expect(flareBlitz.isStabFor(['water']), isFalse);
      expect(flareBlitz.effectivePowerFor(['water'], teraType: 'fire'), 180);
    });

    test('formats PokemonMoveEntry learn method badges properly', () {
      expect(
        const PokemonMoveEntry(slug: 'ember', learnMethod: 'level-up', level: 12)
            .methodBadge,
        'Lv.12',
      );
      expect(
        const PokemonMoveEntry(slug: 'protect', learnMethod: 'machine')
            .methodBadge,
        'TM',
      );
    });

    testWidgets('renders SkillMoveCard and SkillAbilityCard cleanly', (
      tester,
    ) async {
      const move = MoveModel(
        name: 'make-it-rain',
        type: 'steel',
        category: 'special',
        power: 120,
        accuracy: 100,
        pp: 5,
        target: 'All Adjacent Foes',
        description: 'Lowers user Sp. Atk by 1 stage.',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SkillMoveCard(
                  slug: 'make-it-rain',
                  move: move,
                  learnEntry: PokemonMoveEntry(
                    slug: 'make-it-rain',
                    learnMethod: 'level-up',
                    level: 56,
                  ),
                  pokemonTypes: ['steel', 'ghost'],
                ),
                SkillAbilityCard(
                  slot: PokemonAbilitySlot(name: 'good-as-gold'),
                  info: AbilityModel(
                    name: 'good-as-gold',
                    description: 'Full immunity to status moves.',
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Make It Rain'), findsOneWidget);
      expect(find.text('STAB ×1.5'), findsOneWidget);
      expect(find.text('Lv.56'), findsOneWidget);
      expect(find.text('Good As Gold'), findsOneWidget);
    });
  });
}
