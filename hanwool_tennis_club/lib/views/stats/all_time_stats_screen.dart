import 'package:flutter/material.dart';
import 'package:hanwool_tennis_club/models/player_stats.dart';
import 'package:hanwool_tennis_club/services/global_stats_service.dart';

enum StatsType { all, yearly, monthly }

class AllTimeStatsScreen extends StatefulWidget {
  const AllTimeStatsScreen({super.key});

  @override
  State<AllTimeStatsScreen> createState() => _AllTimeStatsScreenState();
}

class _AllTimeStatsScreenState extends State<AllTimeStatsScreen> {
  late Future<List<PlayerStats>> _statsFuture;
  StatsType _currentStatsType = StatsType.all;
  int? _selectedYear;
  int? _selectedMonth;

  @override
  void initState() {
    super.initState();
    _refreshStats();
  }

  void _refreshStats() {
    setState(() {
      _statsFuture = GlobalStatsService().calculateAllTimeStats(
        year: _selectedYear,
        month: _selectedMonth,
      );
    });
  }

  String _getTitle() {
    if (_currentStatsType == StatsType.yearly && _selectedYear != null) {
      return '종합 통계 - $_selectedYear년';
    } else if (_currentStatsType == StatsType.monthly &&
        _selectedYear != null &&
        _selectedMonth != null) {
      return '종합 통계 - $_selectedYear년 $_selectedMonth월';
    } else {
      return '종합 통계 - 전체';
    }
  }

  Future<void> _selectYear() async {
    final int? pickedYear = await showDialog<int>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('연도 선택'),
          content: SizedBox(
            width: 300,
            height: 300,
            child: YearPicker(
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
              selectedDate: DateTime(_selectedYear ?? DateTime.now().year),
              onChanged: (DateTime dateTime) {
                Navigator.pop(context, dateTime.year);
              },
            ),
          ),
        );
      },
    );

    if (pickedYear != null && pickedYear != _selectedYear) {
      setState(() {
        _selectedYear = pickedYear;
        _selectedMonth = null; // 연도 선택 시 월 초기화
        _currentStatsType = StatsType.yearly;
      });
      _refreshStats();
    }
  }

  Future<void> _selectMonth() async {
    final int? pickedYear = await showDialog<int>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('연도 선택'),
          content: SizedBox(
            width: 300,
            height: 300,
            child: YearPicker(
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
              selectedDate: DateTime(_selectedYear ?? DateTime.now().year),
              onChanged: (DateTime dateTime) {
                Navigator.pop(context, dateTime.year);
              },
            ),
          ),
        );
      },
    );

    if (pickedYear == null) return; // 연도 선택 취소 시

    final int? pickedMonth = await showDialog<int>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('월 선택'),
          content: SizedBox(
            width: 300,
            height: 300,
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
              ),
              itemCount: 12,
              itemBuilder: (BuildContext context, int index) {
                final month = index + 1;
                return Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context, month);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedMonth == month
                          ? Theme.of(context).primaryColor
                          : Colors.grey[300],
                      foregroundColor: _selectedMonth == month
                          ? Colors.white
                          : Colors.black,
                    ),
                    child: Text('$month월'),
                  ),
                );
              },
            ),
          ),
        );
      },
    );

    if (pickedMonth != null) {
      setState(() {
        _selectedYear = pickedYear;
        _selectedMonth = pickedMonth;
        _currentStatsType = StatsType.monthly;
      });
      _refreshStats();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_getTitle())),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _currentStatsType = StatsType.all;
                        _selectedYear = null;
                        _selectedMonth = null;
                      });
                      _refreshStats();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _currentStatsType == StatsType.all
                          ? Theme.of(context).primaryColor
                          : Colors.grey[300],
                      foregroundColor: _currentStatsType == StatsType.all
                          ? Colors.white
                          : Colors.black,
                    ),
                    child: const Text('전체 통계'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _selectYear,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _currentStatsType == StatsType.yearly
                          ? Theme.of(context).primaryColor
                          : Colors.grey[300],
                      foregroundColor: _currentStatsType == StatsType.yearly
                          ? Colors.white
                          : Colors.black,
                    ),
                    child: const Text('연도별 통계'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _selectMonth,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _currentStatsType == StatsType.monthly
                          ? Theme.of(context).primaryColor
                          : Colors.grey[300],
                      foregroundColor: _currentStatsType == StatsType.monthly
                          ? Colors.white
                          : Colors.black,
                    ),
                    child: const Text('월별 통계'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<PlayerStats>>(
              future: _statsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('오류: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('표시할 통계 데이터가 없습니다.'));
                }

                final stats = snapshot.data!;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('순위')),
                        DataColumn(label: Text('이름')),
                        DataColumn(label: Text('승')),
                        DataColumn(label: Text('패')),
                        DataColumn(label: Text('득점')),
                        DataColumn(label: Text('실점')),
                        DataColumn(label: Text('득실차')),
                      ],
                      rows: stats.map((s) {
                        return DataRow(
                          cells: [
                            DataCell(Text(s.rank.toString())),
                            DataCell(Text(s.player.name)),
                            DataCell(Text(s.wins.toString())),
                            DataCell(Text(s.losses.toString())),
                            DataCell(Text(s.pointsFor.toString())),
                            DataCell(Text(s.pointsAgainst.toString())),
                            DataCell(Text(s.pointsDifference.toString())),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
