import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/tournament.dart';
import '../../models/member.dart';
import '../../data/database_helper.dart';
import '../match/match_generation_screen.dart';

class TournamentParticipantSelectionScreen extends StatefulWidget {
  final Tournament tournament;

  const TournamentParticipantSelectionScreen({super.key, required this.tournament});

  @override
  State<TournamentParticipantSelectionScreen> createState() => _TournamentParticipantSelectionScreenState();
}

class _TournamentParticipantSelectionScreenState extends State<TournamentParticipantSelectionScreen> {
  List<Member> _allMembers = [];
  List<Member> _filteredMembers = [];
  final List<Member> _selectedParticipants = [];
  final _searchController = TextEditingController();

  late Tournament _currentTournament;

  @override
  void initState() {
    super.initState();
    _currentTournament = widget.tournament;
    _selectedParticipants.addAll(_currentTournament.participants);
    _loadMembers();
    _searchController.addListener(_filterMembers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    final members = await DatabaseHelper.instance.readAllMembers();
    setState(() {
      _allMembers = members;
      _filteredMembers = members;
    });
  }

  void _filterMembers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredMembers = _allMembers.where((member) {
        return member.name.toLowerCase().contains(query);
      }).toList();
    });
  }

  void _onMemberSelected(bool? selected, Member member) {
    setState(() {
      if (selected == true) {
        _selectedParticipants.add(member);
      } else {
        _selectedParticipants.removeWhere((p) => p.id == member.id);
      }
    });
  }

  Future<void> _confirmParticipants() async {
    final participantCount = _selectedParticipants.length;
    if (participantCount < 5 || participantCount > 16) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('참가자는 5명에서 16명 사이여야 합니다.')),
      );
      return;
    }

    final confirmedTournament = _currentTournament.copyWith(
      participants: _selectedParticipants,
      isConfirmed: true, // Lock the tournament
    );

    await DatabaseHelper.instance.updateTournament(confirmedTournament);

    if (mounted) {
      Navigator.of(context).pop(true); // Pop and return true
    }
  }

  @override
  Widget build(BuildContext context) {
    final matchesGenerated = _currentTournament.matchesGenerated;
    final canConfirm = _selectedParticipants.length >= 5 && _selectedParticipants.length <= 16;

    return Scaffold(
      appBar: AppBar(
        title: const Text('참가자 선택'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: '이름으로 참가자 검색',
                prefixIcon: Icon(Icons.search),
              ),
              enabled: !matchesGenerated, // Disable if matches are generated
            ),
            const Divider(height: 24),
            Expanded(
              child: _filteredMembers.isEmpty
                  ? const Center(child: Text('검색 결과가 없거나 등록된 회원이 없습니다.'))
                  : ListView.builder(
                      itemCount: _filteredMembers.length,
                      itemBuilder: (context, index) {
                        final member = _filteredMembers[index];
                        final isSelected = _selectedParticipants.any((p) => p.id == member.id);
                        return CheckboxListTile(
                          title: Text(member.name),
                          subtitle: Text('${member.age}세'),
                          value: isSelected,
                          onChanged: matchesGenerated ? null : (selected) => _onMemberSelected(selected, member), // Disable if matches are generated
                        );
                      },
                    ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: (canConfirm && !matchesGenerated) ? Theme.of(context).primaryColor : Colors.grey, // Disable if matches are generated
                ),
                onPressed: (canConfirm && !matchesGenerated) ? _confirmParticipants : null, // Disable if matches are generated
                child: Text(
                  '${_selectedParticipants.length}명 참가 확정 (5~16명)',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
