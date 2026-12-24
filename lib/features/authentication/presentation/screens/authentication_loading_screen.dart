// This screen shows a loading indicator while authentication is being resolved.

import 'package:flutter/material.dart';

class AuthenticationLoadingScreen extends StatelessWidget {
  const AuthenticationLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
