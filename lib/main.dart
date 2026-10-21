import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'preload_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const NotThatBigCameraApp());
}

class NotThatBigCameraApp extends StatelessWidget {
  const NotThatBigCameraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Not That Big Camera Company',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Kanit',
        scaffoldBackgroundColor: AppColors.ink,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.yellow, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: const StartGate(),
    );
  }
}
