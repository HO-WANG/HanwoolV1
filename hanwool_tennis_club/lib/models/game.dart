import 'member.dart';

class Game {
  final int? id;
  final int tournamentId;
  final int gameOrder; // 몇 번째 경기인지 (1차전, 2차전...)
  final int courtNumber; // 몇 번 코트에서 진행되는지

  // 팀 정보
  final Member team1Player1;
  final Member team1Player2;
  final Member team2Player1;
  final Member team2Player2;

  // 스코어
  int? team1Score;
  int? team2Score;

  Game({
    this.id,
    required this.tournamentId,
    required this.gameOrder,
    required this.courtNumber,
    required this.team1Player1,
    required this.team1Player2,
    required this.team2Player1,
    required this.team2Player2,
    this.team1Score,
    this.team2Score,
  });

  // 데이터베이스 저장을 위한 Map 변환
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tournamentId': tournamentId,
      'gameOrder': gameOrder,
      'courtNumber': courtNumber,
      'team1Player1Id': team1Player1.id,
      'team1Player2Id': team1Player2.id,
      'team2Player1Id': team2Player1.id,
      'team2Player2Id': team2Player2.id,
      'team1Score': team1Score,
      'team2Score': team2Score,
    };
  }

  // Map으로부터 객체 생성을 위한 팩토리 생성자
  // fromMap을 사용하려면 Member 객체를 id로 조회하는 과정이 필요하므로,
  // DatabaseHelper에서 직접 객체를 구성하는 것이 더 효율적일 수 있습니다.
  // 여기서는 toMap 중심으로 구현합니다.

  Game copyWith({
    int? id,
    int? tournamentId,
    int? gameOrder,
    int? courtNumber,
    Member? team1Player1,
    Member? team1Player2,
    Member? team2Player1,
    Member? team2Player2,
    int? team1Score,
    int? team2Score,
  }) {
    return Game(
      id: id ?? this.id,
      tournamentId: tournamentId ?? this.tournamentId,
      gameOrder: gameOrder ?? this.gameOrder,
      courtNumber: courtNumber ?? this.courtNumber,
      team1Player1: team1Player1 ?? this.team1Player1,
      team1Player2: team1Player2 ?? this.team1Player2,
      team2Player1: team2Player1 ?? this.team2Player1,
      team2Player2: team2Player2 ?? this.team2Player2,
      team1Score: team1Score ?? this.team1Score,
      team2Score: team2Score ?? this.team2Score,
    );
  }
}
