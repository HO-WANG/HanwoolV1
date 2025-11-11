import 'package:flutter/material.dart';
import '../../models/player_stats.dart';

class ResultsScreen extends StatelessWidget {
  final List<PlayerStats> stats;

  const ResultsScreen({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('최종 결과 및 순위'),
      ),
      body: SingleChildScrollView(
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
              return DataRow(cells: [
                DataCell(Text(s.rank.toString())),
                DataCell(Text(s.player.name)),
                DataCell(Text(s.wins.toString())),
                DataCell(Text(s.losses.toString())),
                DataCell(Text(s.pointsFor.toString())),
                DataCell(Text(s.pointsAgainst.toString())),
                DataCell(Text(s.pointsDifference.toString())),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }
}
