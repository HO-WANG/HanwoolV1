import 'package:hanwool_tennis_club/models/game.dart';
import 'package:hanwool_tennis_club/models/member.dart';
import 'package:hanwool_tennis_club/models/tournament.dart';

class MatchmakingService {
  List<Game> generateMatches({
    required Tournament tournament,
    required Set<Member> seeds,
  }) {
    final players = tournament.participants;
    final seedIds = seeds.map((s) => s.id).toSet();
    final numPlayers = players.length;

    if (numPlayers < 4) {
      throw Exception('대진표를 생성하려면 최소 4명의 선수가 필요합니다.');
    }

    final totalPlayerGames = numPlayers * 4;
    if (totalPlayerGames % 4 != 0) {
      throw Exception(
        '참가자($numPlayers명) 구성으로 모든 선수가 4경기를 치르는 대진표를 생성할 수 없습니다.',
      );
    }
    final totalGames = totalPlayerGames ~/ 4;

    int numberOfCourts;
    if (numPlayers <= 7) {
      numberOfCourts = 1;
    } else if (numPlayers <= 11) {
      numberOfCourts = 2;
    } else if (numPlayers <= 15) {
      numberOfCourts = 3;
    } else {
      numberOfCourts = 4;
    }

    final playerGameCounts = {for (var p in players) p.id!: 0};
    final partnershipHistory = {for (var p in players) p.id!: <int>{}};
    final List<_Match> generatedMatches = [];

    for (int i = 0; i < totalGames; i++) {
      final match = _findNextValidMatch(
        players,
        seedIds,
        playerGameCounts,
        partnershipHistory,
      );

      if (match == null) {
        throw Exception(
          '${i + 1}번째 경기 생성에 실패했습니다. 모든 조건을 만족하는 대진을 찾을 수 없습니다. 참가 인원이나 시드 구성을 변경해 보세요.',
        );
      }

      generatedMatches.add(match);
      for (var p in match.players) {
        playerGameCounts[p.id!] = playerGameCounts[p.id!]! + 1;
      }
      _updatePartnerships(match, partnershipHistory);
    }

    final games = <Game>[];
    final gamesPerRound = (numPlayers / 4).floor();
    int gameCounter = 0;
    for (final match in generatedMatches) {
      final gameOrder = (gameCounter / gamesPerRound).floor() + 1;
      final courtNumber = (gameCounter % numberOfCourts) + 1;
      games.add(
        Game(
          tournamentId: tournament.id!,
          gameOrder: gameOrder,
          courtNumber: courtNumber,
          team1Player1: match.team1.player1,
          team1Player2: match.team1.player2,
          team2Player1: match.team2.player1,
          team2Player2: match.team2.player2,
        ),
      );
      gameCounter++;
    }

    return games;
  }

  _Match? _findNextValidMatch(
    List<Member> allPlayers,
    Set<int?> seedIds,
    Map<int, int> playerGameCounts,
    Map<int, Set<int>> partnershipHistory,
  ) {
    final availablePlayers = allPlayers
        .where((p) => playerGameCounts[p.id]! < 4)
        .toList();
    availablePlayers.sort(
      (a, b) => playerGameCounts[a.id]!.compareTo(playerGameCounts[b.id]!),
    );

    final combinations = _getCombinations(availablePlayers, 4);

    for (final combo in combinations) {
      final p1 = combo[0], p2 = combo[1], p3 = combo[2], p4 = combo[3];
      final potentialPairs = [
        [_Pair(p1, p2), _Pair(p3, p4)],
        [_Pair(p1, p3), _Pair(p2, p4)],
        [_Pair(p1, p4), _Pair(p2, p3)],
      ];

      for (final pairCombination in potentialPairs) {
        final pair1 = pairCombination[0];
        final pair2 = pairCombination[1];

        if (_isPairValid(pair1, seedIds, partnershipHistory) &&
            _isPairValid(pair2, seedIds, partnershipHistory)) {
          return _Match(pair1, pair2);
        }
      }
    }
    return null;
  }

  Iterable<List<T>> _getCombinations<T>(List<T> list, int k) {
    if (k < 0 || k > list.length) return [];
    if (k == 0) return [[]];
    List<List<T>> result = [];

    void generate(int start, List<T> current) {
      if (current.length == k) {
        result.add(List.from(current));
        return;
      }
      for (int i = start; i < list.length; i++) {
        current.add(list[i]);
        generate(i + 1, current);
        current.removeLast();
      }
    }

    generate(0, []);
    return result;
  }

  bool _isPairValid(
    _Pair pair,
    Set<int?> seedIds,
    Map<int, Set<int>> partnershipHistory,
  ) {
    final p1Id = pair.player1.id!;
    final p2Id = pair.player2.id!;
    if (seedIds.contains(p1Id) && seedIds.contains(p2Id)) return false;
    if (partnershipHistory[p1Id]!.contains(p2Id)) return false;
    return true;
  }

  void _updatePartnerships(_Match match, Map<int, Set<int>> partnerships) {
    final p1 = match.team1.player1.id!;
    final p2 = match.team1.player2.id!;
    final p3 = match.team2.player1.id!;
    final p4 = match.team2.player2.id!;

    partnerships[p1]!.add(p2);
    partnerships[p2]!.add(p1);
    partnerships[p3]!.add(p4);
    partnerships[p4]!.add(p3);
  }
}

class _Pair {
  final Member player1;
  final Member player2;
  _Pair(this.player1, this.player2);
}

class _Match {
  final _Pair team1;
  final _Pair team2;
  late final List<Member> players;
  _Match(this.team1, this.team2) {
    players = [team1.player1, team1.player2, team2.player1, team2.player2];
  }
}
