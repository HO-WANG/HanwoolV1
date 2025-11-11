import 'package:flutter/material.dart';
import 'package:hanwool_tennis_club/data/database_helper.dart';
import 'package:hanwool_tennis_club/models/member.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isLoading = false;
  String _status = '';

  Future<void> _resetMembers() async {
    setState(() {
      _isLoading = true;
      _status = '기존 회원 삭제 중...';
    });

    await DatabaseHelper.instance.deleteAllMembers();

    setState(() {
      _status = '신규 회원 추가 중...';
    });

    final memberNames = [
      '1', '2', '3', '4', '5', '6', '7', '8', '9', 'A', 'B', 'C', 'D', 'E', 'F', 'G'
    ];

    int age = 20;
    for (final name in memberNames) {
      final member = Member(
        name: name,
        phoneNumber: '010-0000-0000', // 임시 데이터
        age: age++,
      );
      await DatabaseHelper.instance.create(member);
    }

    setState(() {
      _isLoading = false;
      _status = '완료: 회원 16명을 새로 추가했습니다.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('설정'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ElevatedButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      title: const Text('만든사람'),
                      content: const Text('한울 테니스 클럽 개발팀'),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: const Text('확인'),
                        ),
                      ],
                    );
                  },
                );
              },
              child: const Text('만든사람 이름 확인'),
            ),
            const SizedBox(height: 24),
            const Text(
              '데이터 관리',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _resetMembers,
              child: const Text('회원 데이터베이스 초기화 (16명 추가)'),
            ),
            const SizedBox(height: 16),
            if (_status.isNotEmpty)
              Text(
                _status,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            if (_isLoading) const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
