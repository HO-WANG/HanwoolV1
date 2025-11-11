import 'package:flutter/material.dart';
import 'package:hanwool_tennis_club/data/database_helper.dart';
import 'package:hanwool_tennis_club/models/member.dart';
import 'package:hanwool_tennis_club/views/member/member_form_screen.dart';

class MemberListScreen extends StatefulWidget {
  const MemberListScreen({super.key});

  @override
  State<MemberListScreen> createState() => _MemberListScreenState();
}

class _MemberListScreenState extends State<MemberListScreen> {
  late Future<List<Member>> _members;

  @override
  void initState() {
    super.initState();
    _refreshMembers();
  }

  void _refreshMembers() {
    setState(() {
      _members = DatabaseHelper.instance.readAllMembers();
    });
  }

  Future<void> _addDummyMembers() async {
    final dbHelper = DatabaseHelper.instance;
    for (int i = 1; i <= 20; i++) {
      final member = Member(
        name: '회원$i',
        phoneNumber: '010-1234-56${i.toString().padLeft(2, '0')}',
        age: 20 + i,
      );
      await dbHelper.create(member);
    }
    _refreshMembers();
  }

  Future<void> _navigateAndRefresh(
    BuildContext context, {
    Member? member,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MemberFormScreen(member: member)),
    );
    _refreshMembers();
  }

  Future<void> _deleteMember(int id) async {
    // Optional: Show a confirmation dialog
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('회원 삭제'),
        content: const Text('정말로 이 회원을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DatabaseHelper.instance.delete(id);
      _refreshMembers();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('회원 목록'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_box),
            onPressed: _addDummyMembers,
            tooltip: '20명 더미 데이터 추가',
          ),
        ],
      ),
      body: FutureBuilder<List<Member>>(
        future: _members,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('오류가 발생했습니다: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('등록된 회원이 없습니다.'));
          }

          final members = snapshot.data!;
          return ListView.builder(
            itemCount: members.length,
            itemBuilder: (context, index) {
              final member = members[index];
              return ListTile(
                title: Text(member.name),
                subtitle: Text(member.phoneNumber),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () =>
                          _navigateAndRefresh(context, member: member),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _deleteMember(member.id!),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateAndRefresh(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
