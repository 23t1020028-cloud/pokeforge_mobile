import 'package:flutter_test/flutter_test.dart';
import 'package:pokeforge_mobile/data/seed_data.dart';
import 'package:pokeforge_mobile/models/team_model.dart';
import 'package:pokeforge_mobile/models/user_model.dart';
import 'package:pokeforge_mobile/services/showdown_codec.dart';
import 'package:pokeforge_mobile/services/stat_calculator.dart';
import 'package:pokeforge_mobile/services/team_analyzer.dart';
import 'package:pokeforge_mobile/services/type_calculator.dart';

void main() {
  group('StatCalculator', () {
    test('calculates standard Lv.50 Garchomp stats accurately', () {
      final garchomp = SeedData.pokemon.firstWhere((p) => p.id == 445);
      final jolly = SeedData.findNature('jolly');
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
        resolvePokemon: (id) =>
            SeedData.pokemon.where((p) => p.id == id).firstOrNull,
        resolveMove: SeedData.findMove,
        resolveNature: SeedData.findNature,
        candidates: SeedData.pokemon,
      );
      expect(analysis.size, 2);
      expect(analysis.coveredTypes, isNotEmpty);

      final paste = ShowdownCodec.exportTeam(
        members: members,
        resolvePokemon: (id) =>
            SeedData.pokemon.where((p) => p.id == id).firstOrNull,
      );
      expect(paste, contains('Incineroar @ Sitrus Berry'));
      expect(paste, contains('Make It Rain'));

      final reimported = ShowdownCodec.importTeam(
        rawText: paste,
        findPokemonBySlug: (slug) =>
            SeedData.pokemon.where((p) => p.name == slug).firstOrNull,
      );
      expect(reimported.warnings, isEmpty);
      expect(reimported.members.length, 2);
      expect(reimported.members.first.evs['hp'], 244);
    });
  });

  group('UserModel DummyJSON parsing', () {
    test('parses DummyJSON login response correctly', () {
      final user = UserModel.fromDummyJson({
        'id': 1,
        'username': 'emilys',
        'email': 'emily.johnson@x.dummyjson.com',
        'firstName': 'Emily',
        'lastName': 'Johnson',
        'image': 'https://dummyjson.com/icon/emilys/128',
      }, token: 'jwt_demo');
      expect(user.fullName, 'Emily Johnson');
      expect(user.initials, 'EJ');
      expect(user.accessToken, 'jwt_demo');
    });
  });
}
