import 'package:flutter/material.dart';
import '../../models/tournament.dart';
import 'tournament_participant_selection_screen.dart';
import 'tournament_form_screen.dart'; // Add missing import

class TournamentEditSelectionScreen extends StatelessWidget {
  final Tournament tournament;

  const TournamentEditSelectionScreen({super.key, required this.tournament});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('수정 옵션 선택'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => TournamentFormScreen(
                      tournament: tournament,
                      mode: TournamentFormMode.editBasic,
                    ),
                  ),
                );
              },
              child: const Text('기본 정보 수정'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async { // Make async
                final result = await Navigator.of(context).push<bool>( // Await the result
                  MaterialPageRoute(
                    builder: (context) => TournamentParticipantSelectionScreen(
                      tournament: tournament,
                    ),
                  ),
                );
                if (result == true && context.mounted) {
                  Navigator.of(context).pop(true); // Pop this screen too
                }
              },
              child: const Text('참가자 수정'),
            ),
          ],
        ),
      ),
    );
  }
}
