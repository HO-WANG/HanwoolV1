import 'package:flutter/material.dart';
import '../../models/member.dart';
import '../../data/database_helper.dart';

class MemberFormScreen extends StatefulWidget {
  final Member? member; // 수정할 멤버 정보 (없으면 새로 추가)

  const MemberFormScreen({super.key, this.member});

  @override
  State<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends State<MemberFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late String _phoneNumber;
  late int _age;

  @override
  void initState() {
    super.initState();
    // 기존 멤버 정보가 있으면 해당 정보로 폼을 초기화
    _name = widget.member?.name ?? '';
    _phoneNumber = widget.member?.phoneNumber ?? '';
    _age = widget.member?.age ?? 0;
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final member = Member(
        id: widget.member?.id,
        name: _name,
        phoneNumber: _phoneNumber,
        age: _age,
      );

      if (widget.member == null) {
        // 멤버 추가
        await DatabaseHelper.instance.create(member);
      } else {
        // 멤버 수정
        await DatabaseHelper.instance.update(member);
      }

      if (mounted) {
        Navigator.of(context).pop(); // 이전 화면으로 돌아가기
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.member == null ? '멤버 추가' : '멤버 수정'),
        actions: [
          IconButton(icon: const Icon(Icons.save), onPressed: _submitForm),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: <Widget>[
              TextFormField(
                initialValue: _name,
                decoration: const InputDecoration(labelText: '이름'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '이름을 입력하세요.';
                  }
                  return null;
                },
                onSaved: (value) => _name = value!,
              ),
              TextFormField(
                initialValue: _phoneNumber,
                decoration: const InputDecoration(labelText: '휴대폰 번호'),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '휴대폰 번호를 입력하세요.';
                  }
                  return null;
                },
                onSaved: (value) => _phoneNumber = value!,
              ),
              TextFormField(
                initialValue: _age == 0 ? '' : _age.toString(),
                decoration: const InputDecoration(labelText: '나이'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null ||
                      value.isEmpty ||
                      int.tryParse(value) == null) {
                    return '유효한 나이를 입력하세요.';
                  }
                  return null;
                },
                onSaved: (value) => _age = int.parse(value!),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
