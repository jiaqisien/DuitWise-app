import 'package:flutter/material.dart';

class DuitWiseApp extends StatelessWidget {
  const DuitWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DuitWise',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('DuitWise')),
        body: const Center(child: Text('Welcome to DuitWise')),
      ),
    );
  }
}
