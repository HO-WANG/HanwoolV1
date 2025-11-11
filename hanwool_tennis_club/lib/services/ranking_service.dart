import '../models/tournament.dart';
import '../models/game.dart';
import '../models/player_stats.dart';
import '../models/member.dart';

class RankingService {
  List<PlayerStats> calculateRankings({
    required Tournament tournament,
    required List<Game> games,
  }) {
    final Map<int, PlayerStats> statsMap = {};

    // 1. 모든 참가자에 대한 PlayerStats 객체 초기화
    for (final player in tournament.participants) {
      statsMap[player.id!] = PlayerStats(player: player);
    }

    // 2. 모든 경기를 순회하며 승/패 및 득실 계산
    for (final game in games) {
      if (game.team1Score == null || game.team2Score == null) continue;

      final bool team1Won = game.team1Score! > game.team2Score!;
      
      // 팀1 선수들 스탯 업데이트
      _updatePlayerStat(statsMap, game.team1Player1, game.team1Score!, game.team2Score!, team1Won);
      _updatePlayerStat(statsMap, game.team1Player2, game.team1Score!, game.team2Score!, team1Won);

      // 팀2 선수들 스탯 업데이트
      _updatePlayerStat(statsMap, game.team2Player1, game.team2Score!, game.team1Score!, !team1Won);
      _updatePlayerStat(statsMap, game.team2Player2, game.team2Score!, game.team1Score!, !team1Won);
    }

    // 3. Map을 List로 변환하고 순위 결정 로직에 따라 정렬
    final sortedStats = statsMap.values.toList();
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

  void _updatePlayerStat(Map<int, PlayerStats> statsMap, Member player, int scoreFor, int scoreAgainst, bool isWinner) {
    final stat = statsMap[player.id!]!;
    statsMap[player.id!] = PlayerStats(
      player: player,
      wins: stat.wins + (isWinner ? 1 : 0),
      losses: stat.losses + (isWinner ? 0 : 1),
      pointsFor: stat.pointsFor + scoreFor,
      pointsAgainst: stat.pointsAgainst + scoreAgainst,
      pointsDifference: stat.pointsDifference + (scoreFor - scoreAgainst),
    );
  }
}
