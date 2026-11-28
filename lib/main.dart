import 'package:flutter/material.dart';

import 'ui/colors.dart';
import 'ui/simulator_page.dart';

void main() => runApp(const ArqApp());

class ArqApp extends StatelessWidget {
  const ArqApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ARQ 协议',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, surface: Colors.white),
      scaffoldBackgroundColor: canvasColor,
      fontFamily: 'PingFang SC',
    ),
    home: const SimulatorPage(),
  );
}
