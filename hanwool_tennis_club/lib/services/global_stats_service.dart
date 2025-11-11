import 'package:hanwool_tennis_club/data/database_helper.dart';
import 'package:hanwool_tennis_club/models/member.dart';
import 'package:hanwool_tennis_club/models/player_stats.dart';
import 'package:hanwool_tennis_club/models/game.dart';

class GlobalStatsService {
  Future<List<PlayerStats>> calculateAllTimeStats({int? year, int? month}) async {
    final allTournaments = await DatabaseHelper.instance.readAllTournaments();
    final endedTournaments = allTournaments.where((t) => t.isEnded).toList();

    final List<Game> allEndedGames = [];
    for (final tournament in endedTournaments) {
      final games = await DatabaseHelper.instance.readGamesForTournament(tournament.id!, year: year, month: month); // Pass year and month
      allEndedGames.addAll(games);
    }

    final Map<int, PlayerStats> statsMap = {};

    // 1. 모든 게임에 등장하는 플레이어에 대한 PlayerStats 객체 초기화
    //    (탈퇴한 회원도 통계에 포함될 수 있도록)
    for (final game in allEndedGames) {
      if (game.team1Player1.id != null && !statsMap.containsKey(game.team1Player1.id)) {
        statsMap[game.team1Player1.id!] = PlayerStats(player: game.team1Player1);
      }
      if (game.team1Player2.id != null && !statsMap.containsKey(game.team1Player2.id)) {
        statsMap[game.team1Player2.id!] = PlayerStats(player: game.team1Player2);
      }
      if (game.team2Player1.id != null && !statsMap.containsKey(game.team2Player1.id)) {
        statsMap[game.team2Player1.id!] = PlayerStats(player: game.team2Player1);
      }
      if (game.team2Player2.id != null && !statsMap.containsKey(game.team2Player2.id)) {
        statsMap[game.team2Player2.id!] = PlayerStats(player: game.team2Player2);
      }
    }

    // 2. 모든 경기를 순회하며 승/패 및 득실 계산
    for (final game in allEndedGames) {
      if (game.team1Score == null || game.team2Score == null) continue;

      final bool team1Won = game.team1Score! > game.team2Score!;

      // 팀1 선수들 스탯 업데이트
      _updatePlayerStat(
        statsMap,
        game.team1Player1,
        game.team1Score!,
        game.team2Score!,
        team1Won,
      );
      _updatePlayerStat(
        statsMap,
        game.team1Player2,
        game.team1Score!,
        game.team2Score!,
        team1Won,
      );

      // 팀2 선수들 스탯 업데이트
      _updatePlayerStat(
        statsMap,
        game.team2Player1,
        game.team2Score!,
        game.team1Score!,
        !team1Won,
      );
      _updatePlayerStat(
        statsMap,
        game.team2Player2,
        game.team2Score!,
        game.team1Score!,
        !team1Won,
      );
    }

    // 3. Map을 List로 변환하고 순위 결정 로직에 따라 정렬
    final sortedStats = statsMap.values.toList();
    // 게임에 참여하지 않은 플레이어는 통계에서 제외
    sortedStats.removeWhere((stat) => stat.wins == 0 && stat.losses == 0);

    sortedStats.sort((a, b) {
      // 1순위: 총 승수 (내림차순)
      if (a.wins != b.wins) {
        return b.wins.compareTo(a.wins);
      }
      // 2순위: 총 득점 (내림차순)
      if (a.pointsFor != b.pointsFor) {
        return b.pointsFor.compareTo(a.pointsFor);
      }
      // 3순위: 선수 나이 (내림차순 - 고령)
      return b.player.age.compareTo(a.player.age);
    });

    // 4. 최종 순위 부여
    for (int i = 0; i < sortedStats.length; i++) {
      sortedStats[i].rank = i + 1;
    }

    return sortedStats;
  }

  void _updatePlayerStat(
    Map<int, PlayerStats> statsMap,
    Member player,
    int scoreFor,
    int scoreAgainst,
    bool isWinner,
  ) {
    // statsMap에 해당 플레이어가 없을 경우를 대비 (이론상 발생하면 안됨)
    if (player.id == null) return; // ID가 없는 플레이어는 처리하지 않음

    if (!statsMap.containsKey(player.id)) {
      statsMap[player.id!] = PlayerStats(player: player);
    }

    final stat = statsMap[player.id!]!;
    statsMap[player.id!] = PlayerStats(
      player: player,
      rank: stat.rank, // 순위는 나중에 일괄 부여되므로 기존 값 유지
      wins: stat.wins + (isWinner ? 1 : 0),
      losses: stat.losses + (isWinner ? 0 : 1),
      pointsFor: stat.pointsFor + scoreFor,
      pointsAgainst: stat.pointsAgainst + scoreAgainst,
      pointsDifference: stat.pointsDifference + (scoreFor - scoreAgainst),
    );
  }
}
