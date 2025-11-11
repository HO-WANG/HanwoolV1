import 'package:flutter/material.dart';
import 'views/main_screen.dart';

void main() {
  runApp(const HanwoolTennisClubApp());
}

class HanwoolTennisClubApp extends StatelessWidget {
  const HanwoolTennisClubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '한울 테니스 클럽',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const MainScreen(), // 앱의 첫 화면
    );
  }
}
