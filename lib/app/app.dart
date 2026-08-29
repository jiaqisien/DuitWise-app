import 'package:flutter/material.dart';

import 'router.dart';
import 'theme.dart';

class DuitWiseApp extends StatelessWidget {
  const DuitWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'DuitWise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}
