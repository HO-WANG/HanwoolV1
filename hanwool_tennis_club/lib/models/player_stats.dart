import 'member.dart';

class PlayerStats {
  final Member player;
  final int wins;
  final int losses;
  final int pointsFor; // 총 득점
  final int pointsAgainst; // 총 실점
  final int pointsDifference; // 득실차
  int rank;

  PlayerStats({
    required this.player,
    this.wins = 0,
    this.losses = 0,
    this.pointsFor = 0,
    this.pointsAgainst = 0,
    this.pointsDifference = 0,
    this.rank = 0,
  });
}
