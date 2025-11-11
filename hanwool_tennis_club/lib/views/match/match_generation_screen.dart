import 'dart:math';
import 'package:flutter/material.dart';
import '../../models/tournament.dart';
import '../../models/member.dart';
import '../../services/matchmaking_service.dart';
import '../../data/database_helper.dart';

class MatchGenerationScreen extends StatefulWidget {
  final Tournament tournament;

  const MatchGenerationScreen({super.key, required this.tournament});

  @override
  State<MatchGenerationScreen> createState() => _MatchGenerationScreenState();
}

class _MatchGenerationScreenState extends State<MatchGenerationScreen> {
  final Set<Member> _selectedSeeds = {};
  late final int _n;
  late final int _maxSeeds;
  late final bool _canSeed;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _n = widget.tournament.participants.length;

    if (_n >= 5) {
      _maxSeeds = 2 * (_n / 4).floor();
    } else {
      _maxSeeds = 0;
    }
    _canSeed = _maxSeeds >= 2 && _n >= 6;
  }

  void _onSeedSelected(bool? selected, Member member) {
    if (!_canSeed) return;

    setState(() {
      if (selected == true) {
        if (_selectedSeeds.length < _maxSeeds) {
          _selectedSeeds.add(member);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('최대 시드 수($_maxSeeds명)를 초과할 수 없습니다.')),
          );
        }
      } else {
        _selectedSeeds.removeWhere((s) => s.id == member.id);
      }
    });
  }

  Future<void> _generateMatches() async {
    if (_isGenerating) return;

    // if (_canSeed && _selectedSeeds.length < 2) {
    //   ScaffoldMessenger.of(
    //     context,
    //   ).showSnackBar(const SnackBar(content: Text('시드는 2명 이상 선택해야 합니다.')));
    //   return;
    // }

    setState(() {
      _isGenerating = true;
    });

    try {
      final service = MatchmakingService();
      final games = service.generateMatches(
        tournament: widget.tournament,
        seeds: _selectedSeeds,
      );

      if (games.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('조건을 만족하는 대진표 생성에 실패했습니다. 참가 인원이나 시드를 조정해 보세요.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
      } else {
        await DatabaseHelper.instance.createGames(games);
        final seedIds = _selectedSeeds.map((member) => member.id!).toSet();
        await DatabaseHelper.instance.updateSeedsAndMatchesGeneratedForTournament(
          widget.tournament.id!,
          seedIds,
          true,
        );
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('오류 발생: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final participants = widget.tournament.participants;

    String seedInstruction;
    if (!_canSeed) {
      seedInstruction = '참가자 수가 $_n명인 경우 시드를 배정할 수 없습니다.';
    } else {
      seedInstruction = '시드를 배정하려면 2명 이상 $_maxSeeds명 이하로 선택하세요. (선택사항)';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('대진표 생성'),
        actions: [
          if (_isGenerating)
            const Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _generateMatches,
              tooltip: '생성 완료',
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              seedInstruction,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: participants.length,
              itemBuilder: (context, index) {
                final member = participants[index];
                final isSelected = _selectedSeeds.any((s) => s.id == member.id);
                return CheckboxListTile(
                  title: Text(member.name),
                  subtitle: Text('${member.age}세'),
                  value: isSelected,
                  onChanged: _canSeed
                      ? (selected) => _onSeedSelected(selected, member)
                      : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
