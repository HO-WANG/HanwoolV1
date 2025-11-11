import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/tournament.dart';
import '../../models/member.dart';
import '../../data/database_helper.dart';
import '../match/match_generation_screen.dart';
import 'tournament_participant_selection_screen.dart'; // Import new screen

enum TournamentFormMode { create, editBasic, editParticipants }

class TournamentFormScreen extends StatefulWidget {
  final Tournament? tournament;
  final TournamentFormMode mode;

  const TournamentFormScreen({
    super.key,
    this.tournament,
    this.mode = TournamentFormMode.create,
  });

  @override
  State<TournamentFormScreen> createState() => _TournamentFormScreenState();
}

class _TournamentFormScreenState extends State<TournamentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late DateTime _tournamentDate;
  late String _location; // New field for tournament location

  // These are no longer needed in this screen
  // List<Member> _allMembers = [];
  // List<Member> _filteredMembers = [];
  // final List<Member> _selectedParticipants = [];
  // final _searchController = TextEditingController();

  // int _currentStep = 0; // For multi-step creation - no longer needed

  bool get isEditing => widget.tournament != null;
  bool get isCreating => widget.mode == TournamentFormMode.create;

  @override
  void initState() {
    super.initState();
    _name = widget.tournament?.name ?? '';
    _tournamentDate = widget.tournament?.tournamentDate ?? DateTime.now();
    _location = widget.tournament?.location ?? ''; // Initialize new field

    // These are no longer needed in this screen
    // if (isEditing) {
    //   _selectedParticipants.addAll(widget.tournament!.participants);
    //   _loadMembers();
    //   _searchController.addListener(_filterMembers);
    // }
  }

  @override
  void dispose() {
    // _searchController.dispose(); // No longer needed
    super.dispose();
  }

  // These are no longer needed in this screen
  // Future<void> _loadMembers() async { ... }
  // void _filterMembers() { ... }
  // void _onMemberSelected(bool? selected, Member member) { ... }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _tournamentDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (pickedDate != null && pickedDate != _tournamentDate) {
      setState(() {
        _tournamentDate = pickedDate;
      });
    }
  }

  Future<void> _saveBasicInfo() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    var tournamentToSave = Tournament(
      id: widget.tournament?.id,
      name: _name,
      tournamentDate: _tournamentDate,
      location: _location,
      // participants: _selectedParticipants, // Participants handled in separate screen
      isConfirmed: widget.tournament?.isConfirmed ?? false,
      matchesGenerated: widget.tournament?.matchesGenerated ?? false,
      isEnded: widget.tournament?.isEnded ?? false,
    );

    if (isEditing) {
      await DatabaseHelper.instance.updateTournament(tournamentToSave);
    } else {
      // For creation, create the tournament first to get an ID
      final createdTournament = await DatabaseHelper.instance.createTournament(
        tournamentToSave,
      );
      tournamentToSave =
          createdTournament; // Update tournamentToSave with the ID
    }

    if (mounted) {
      if (isCreating) {
        // Navigate to participant selection screen, passing the tournament with ID
        final result = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (context) => TournamentParticipantSelectionScreen(
              tournament: tournamentToSave,
            ),
          ),
        );
        if (result == true) {
          Navigator.of(context).pop(true); // Pop this screen with result
        }
      } else if (widget.mode == TournamentFormMode.editBasic) {
        Navigator.of(context).pop(true); // Pop with result for basic info edit
      }
    }
  }

  // _confirmAndGenerateMatches is moved to TournamentParticipantSelectionScreen

  @override
  Widget build(BuildContext context) {
    final matchesGenerated = widget.tournament?.matchesGenerated ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        actions: [
          if (widget.mode ==
              TournamentFormMode
                  .editBasic) // Save button for basic info editing
            IconButton(icon: const Icon(Icons.save), onPressed: _saveBasicInfo),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      initialValue: _name,
                      decoration: const InputDecoration(labelText: '대회명'),
                      validator: (value) => (value == null || value.isEmpty)
                          ? '대회명을 입력하세요.'
                          : null,
                      onSaved: (value) => _name = value!,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: _location,
                      decoration: const InputDecoration(
                        labelText: '대회 장소 (선택 사항)',
                      ),
                      onSaved: (value) => _location = value ?? '',
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '대회 날짜: ${DateFormat('yyyy-MM-dd').format(_tournamentDate)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: _pickDate,
                          child: const Text('날짜 선택'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (isCreating) // Show 'Select Participants' button only when creating
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed:
                              _saveBasicInfo, // Validate and navigate to participant selection
                          child: const Text('참가자 선택'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getAppBarTitle() {
    switch (widget.mode) {
      case TournamentFormMode.create:
        return '대회 생성 (기본 정보)';
      case TournamentFormMode.editBasic:
        return '대회 기본 정보 수정';
      case TournamentFormMode.editParticipants:
        return '참가자 수정'; // This mode will be handled by TournamentParticipantSelectionScreen
    }
  }

  // _buildParticipantEditor is moved to TournamentParticipantSelectionScreen
}
