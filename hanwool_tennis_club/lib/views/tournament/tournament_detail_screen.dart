import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import '../../models/tournament.dart';
import '../../models/game.dart';
import '../../models/member.dart';
import '../../data/database_helper.dart';
import '../match/match_generation_screen.dart';
import '../results/results_screen.dart';
import '../../services/ranking_service.dart';
import 'tournament_edit_selection_screen.dart';
import 'tournament_participant_selection_screen.dart';

class TournamentDetailScreen extends StatefulWidget {
  final Tournament tournament;

  const TournamentDetailScreen({super.key, required this.tournament});

  @override
  State<TournamentDetailScreen> createState() => _TournamentDetailScreenState();
}

class _TournamentDetailScreenState extends State<TournamentDetailScreen> {
  late Tournament _tournament;
  late Future<List<Game>> _gamesFuture;
  late Map<int, Member> _participantMap;

  @override
  void initState() {
    super.initState();
    _tournament = widget.tournament;
    _participantMap = {for (var p in _tournament.participants) p.id!: p};
    _gamesFuture = DatabaseHelper.instance.readGamesForTournament(
      _tournament.id!,
    );
  }

  Future<void> _reloadTournamentData() async {
    final tournaments = await DatabaseHelper.instance.readAllTournaments();
    final updatedTournament = tournaments.firstWhere(
      (t) => t.id == _tournament.id,
    );
    setState(() {
      _tournament = updatedTournament;
      _participantMap = {for (var p in _tournament.participants) p.id!: p};
      _gamesFuture = DatabaseHelper.instance.readGamesForTournament(
        _tournament.id!,
      );
    });
  }

  String _getPlayerDisplayName(Member player) {
    if (player.isSeed) {
      return '${player.name} (S)';
    }
    return player.name;
  }

  Future<void> _navigateToEditSelection() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) =>
            TournamentEditSelectionScreen(tournament: _tournament),
      ),
    );

    if (result == true && mounted) {
      _reloadTournamentData();
    }
  }

  Future<void> _navigateToParticipantSelection() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) =>
            TournamentParticipantSelectionScreen(tournament: _tournament),
      ),
    );

    if (result == true && mounted) {
      _reloadTournamentData();
    }
  }

  Future<void> _navigateToMatchGeneration() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MatchGenerationScreen(tournament: _tournament),
      ),
    );
    _reloadTournamentData();
  }

  Future<void> _showScoreInputDialog(Game game) async {
    if (_tournament.isEnded) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('종료된 대회는 스코어를 수정할 수 없습니다.')));
      return;
    }

    final updatedGame = await showDialog<Game>(
      context: context,
      builder: (BuildContext context) {
        return _buildScoreDialog(context, game);
      },
    );

    if (updatedGame != null) {
      setState(() {
        // To refresh the UI with the new score, we need to reload the future.
        _gamesFuture = DatabaseHelper.instance.readGamesForTournament(
          _tournament.id!,
        );
      });
    }
  }

  AlertDialog _buildScoreDialog(BuildContext context, Game game) {
    final formKey = GlobalKey<FormState>();
    int? team1Score = game.team1Score;
    int? team2Score = game.team2Score;
    final team1Name =
        '${_getPlayerDisplayName(game.team1Player1)}, ${_getPlayerDisplayName(game.team1Player2)}';
    final team2Name =
        '${_getPlayerDisplayName(game.team2Player1)}, ${_getPlayerDisplayName(game.team2Player2)}';

    return AlertDialog(
      title: const Text('스코어 입력'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              initialValue: team1Score?.toString(),
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: team1Name),
              validator: (value) =>
                  (value == null || int.tryParse(value) == null)
                  ? '숫자를 입력하세요.'
                  : null,
              onSaved: (value) => team1Score = int.parse(value!),
            ),
            TextFormField(
              initialValue: team2Score?.toString(),
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: team2Name),
              validator: (value) =>
                  (value == null || int.tryParse(value) == null)
                  ? '숫자를 입력하세요.'
                  : null,
              onSaved: (value) => team2Score = int.parse(value!),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          child: const Text('취소'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        TextButton(
          child: const Text('저장'),
          onPressed: () async {
            if (formKey.currentState!.validate()) {
              formKey.currentState!.save();
              final newGame = game.copyWith(
                team1Score: team1Score,
                team2Score: team2Score,
              );
              final navigator = Navigator.of(context);
              await DatabaseHelper.instance.updateGameScore(newGame);
              if (mounted) {
                navigator.pop(newGame);
              }
            }
          },
        ),
      ],
    );
  }

  bool _areAllScoresEntered(List<Game> games) {
    return games.every(
      (game) => game.team1Score != null && game.team2Score != null,
    );
  }

  Future<void> _endTournament() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('대회 종료'),
          content: const Text(
            '모든 스코어가 입력되었습니다. 대회를 종료하시겠습니까? 종료 후에는 스코어를 수정할 수 없습니다.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('종료'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await DatabaseHelper.instance.updateTournamentIsEndedStatus(
        _tournament.id!,
        true,
      );
      _reloadTournamentData();
    }
  }

  void _navigateToResults(List<Game> games) {
    final rankingService = RankingService();
    final stats = rankingService.calculateRankings(
      tournament: _tournament,
      games: games,
    );

    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => ResultsScreen(stats: stats)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tournament.name),
        actions: [
          if (!_tournament.isConfirmed &&
              !_tournament
                  .isEnded) // Only show edit button if not confirmed and not ended
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: '참가자 수정',
              onPressed: _navigateToEditSelection,
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('대회 날짜'),
            Text(
              _tournament.tournamentDate.toLocal().toString().split(' ')[0],
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            _buildSectionTitle('참가자 (${_tournament.participants.length}명)'),
            Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              children: _tournament.participants
                  .map((p) => Chip(label: Text(_getPlayerDisplayName(p))))
                  .toList(),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Game>>(
                future: _gamesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('오류: ${snapshot.error}'));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: _tournament.isConfirmed
                          ? ElevatedButton(
                              onPressed: _navigateToMatchGeneration,
                              child: const Text('대진표 생성하기'),
                            )
                          : ElevatedButton(
                              onPressed: _navigateToParticipantSelection,
                              child: const Text('참가자 선택하기'),
                            ),
                    );
                  }
                  return _buildGamesList(snapshot.data!);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGamesList(List<Game> games) {
    final groupedGames = groupBy(games, (Game game) => game.gameOrder);
    final allScoresEntered = _areAllScoresEntered(games);

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            key: const PageStorageKey('tournament_games_list'),
            itemCount: groupedGames.length,
            itemBuilder: (context, index) {
              final round = groupedGames.keys.elementAt(index);
              final roundGames = groupedGames[round]!;
              return Card(
                margin: const EdgeInsets.symmetric(
                  vertical: 8.0,
                  horizontal: 4.0,
                ),
                child: ExpansionTile(
                  key: PageStorageKey(round),
                  initiallyExpanded: true,
                  title: Text(
                    '$round차전',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),

                  children: roundGames.map((game) {
                    final team1 =
                        '${_getPlayerDisplayName(game.team1Player1)}, ${_getPlayerDisplayName(game.team1Player2)}';
                    final team2 =
                        '${_getPlayerDisplayName(game.team2Player1)}, ${_getPlayerDisplayName(game.team2Player2)}';
                    final score =
                        (game.team1Score != null && game.team2Score != null)
                        ? '${game.team1Score} : ${game.team2Score}'
                        : '스코어 입력';
                    return ListTile(
                      title: Text('$team1 vs $team2'),
                      subtitle: Text('코트 ${game.courtNumber}'),
                      trailing: Text(
                        score,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      onTap: _tournament.isEnded
                          ? null
                          : () => _showScoreInputDialog(game),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              if (!_tournament.isEnded && allScoresEntered)
                ElevatedButton(
                  onPressed: _endTournament,
                  child: const Text('대회 종료'),
                ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => _navigateToResults(games),
                child: const Text('결과 및 순위 보기'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}
