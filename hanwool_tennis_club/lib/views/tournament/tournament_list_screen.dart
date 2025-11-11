import 'package:flutter/material.dart';
import '../../models/tournament.dart';
import '../../data/database_helper.dart';
import 'tournament_form_screen.dart';
import 'tournament_detail_screen.dart';
import 'tournament_edit_selection_screen.dart';

enum TournamentFilter {
  all,
  inProgress,
  ended,
}

class TournamentListScreen extends StatefulWidget {
  const TournamentListScreen({super.key});

  @override
  State<TournamentListScreen> createState() => _TournamentListScreenState();
}

class _TournamentListScreenState extends State<TournamentListScreen> {
  late Future<List<Tournament>> _tournamentsFuture;
  TournamentFilter _selectedFilter = TournamentFilter.all;
  bool _isSearching = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _refreshTournaments();
  }

  void _refreshTournaments() {
    setState(() {
      _tournamentsFuture = DatabaseHelper.instance.readAllTournaments().then((allTournaments) {
        List<Tournament> filteredTournaments = allTournaments;

        // Apply filter
        if (_selectedFilter == TournamentFilter.inProgress) {
          filteredTournaments = filteredTournaments.where((t) => !t.isEnded).toList();
        } else if (_selectedFilter == TournamentFilter.ended) {
          filteredTournaments = filteredTournaments.where((t) => t.isEnded).toList();
        }

        // Apply search query
        if (_searchQuery.isNotEmpty) {
          filteredTournaments = filteredTournaments.where((t) =>
              t.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              t.participants.any((p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase()))
          ).toList();
        }

        return filteredTournaments;
      });
    });
  }

  Future<void> _navigateToCreateOrEdit({Tournament? tournament}) async {
    if (tournament == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const TournamentFormScreen(mode: TournamentFormMode.create),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => TournamentEditSelectionScreen(tournament: tournament),
        ),
      );
    }
    _refreshTournaments();
  }

  Future<void> _navigateToDetail(Tournament tournament) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TournamentDetailScreen(tournament: tournament),
      ),
    );
    _refreshTournaments();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                    _refreshTournaments();
                  });
                },
                decoration: const InputDecoration(
                  hintText: '대회 이름 또는 참가자 검색',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.white70),
                ),
                style: const TextStyle(color: Colors.black, fontSize: 18),
                autofocus: true,
              )
            : const Text('대회 목록'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchQuery = ''; // 검색 모드 종료 시 검색어 초기화
                }
                _refreshTournaments();
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _navigateToCreateOrEdit(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: TournamentFilter.values.map((filter) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _selectedFilter = filter;
                          _refreshTournaments();
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _selectedFilter == filter
                            ? Theme.of(context).primaryColor
                            : Colors.grey[300],
                        foregroundColor: _selectedFilter == filter
                            ? Colors.white
                            : Colors.black,
                      ),
                      child: Text(
                        filter == TournamentFilter.all ? '전체' :
                        filter == TournamentFilter.inProgress ? '진행중' : '종료',
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Tournament>>(
              future: _tournamentsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('오류가 발생했습니다: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('등록된 대회가 없습니다.'));
                }

                final tournaments = snapshot.data!;
                return ListView.builder(
                  itemCount: tournaments.length,
                  itemBuilder: (context, index) {
                    final tournament = tournaments[index];
                    return Dismissible(
                      key: ValueKey(tournament.id),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (direction) async {
                        final bool? confirm = await showDialog<bool>(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: const Text('대회 삭제'),
                              content: const Text('정말 이 대회를 삭제하시겠습니까? 모든 관련 경기 정보도 삭제됩니다.'),
                              actions: <Widget>[
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(false),
                                  child: const Text('취소'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(true),
                                  child: const Text('삭제'),
                                ),
                              ],
                            );
                          },
                        );
                        if (confirm == true) {
                          await DatabaseHelper.instance.deleteTournament(tournament.id!);
                          _refreshTournaments();
                          return true; // Dismiss the item
                        } else {
                          return false; // Do not dismiss the item
                        }
                      },
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      child: ListTile(
                        title: Text(tournament.name + (tournament.isEnded ? " (종료)" : "")),
                        subtitle: Text(
                          '${tournament.tournamentDate.toLocal().toString().split(' ')[0]} / ${tournament.participants.length}명 참가',
                        ),
                        onTap: () => _navigateToDetail(tournament),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _navigateToCreateOrEdit(tournament: tournament),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
