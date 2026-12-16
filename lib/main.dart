/// 云梦仙途 · 入口
library;

import 'package:flutter/material.dart';
import 'screens/title_screen.dart';

void main() {
  runApp(const YunmengApp());
}

class YunmengApp extends StatelessWidget {
  const YunmengApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '云梦仙途',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E1220),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB33A2B),
          brightness: Brightness.dark,
          surface: const Color(0xFF181D2E),
        ),
        fontFamily: 'PingFang SC',
      ),
      home: const TitleScreen(),
    );
  }
}
