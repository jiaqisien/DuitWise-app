import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../application/authentication_controller.dart';
import 'widgets/auth_form_field.dart';
import 'widgets/auth_page_layout.dart';
import 'widgets/auth_primary_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() {
    return _LoginScreenState();
  }
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _hidePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Email is required';
    }

    if (!email.contains('@') || !email.contains('.')) {
      return 'Enter a valid email address';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    return null;
  }

  Future<void> _submitLogin() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final succeeded = await ref
        .read(authenticationControllerProvider.notifier)
        .signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (!mounted) {
      return;
    }

    if (succeeded) {
      context.go(AppRoutes.home);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to sign in. Check your credentials and try again.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authenticationState = ref.watch(authenticationControllerProvider);

    final isLoading = authenticationState.isLoading;

    return AuthPageLayout(
      formKey: _formKey,
      title: 'Welcome Back',
      titleFontSize: 27,
      curveHeight: 7,
      rotationAmount: 0.08,
      characterSpacing: 0.4,
      mascotAsset: 'assets/images/duitwise_mascot.png',
      topSpacing: 48,
      children: [
        AuthFormField(
          controller: _emailController,
          hintText: 'Email',
          prefixIcon: Icons.email_outlined,
          enabled: !isLoading,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          validator: _validateEmail,
        ),
        const SizedBox(height: 26),
        AuthFormField(
          controller: _passwordController,
          hintText: 'Password',
          prefixIcon: Icons.lock_outline,
          enabled: !isLoading,
          obscureText: _hidePassword,
          textInputAction: TextInputAction.done,
          validator: _validatePassword,
          onFieldSubmitted: (_) {
            if (!isLoading) {
              _submitLogin();
            }
          },
          suffixIcon: IconButton(
            tooltip: _hidePassword ? 'Show password' : 'Hide password',
            onPressed: isLoading
                ? null
                : () {
                    setState(() {
                      _hidePassword = !_hidePassword;
                    });
                  },
            icon: Icon(
              _hidePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
        const SizedBox(height: 40),
        AuthPrimaryButton(
          label: 'Sign In',
          isLoading: isLoading,
          height: 37,
          progressSize: 18,
          onPressed: _submitLogin,
        ),
        const SizedBox(height: 18),
        AuthNavigationLink(
          text: 'Create an account',
          onPressed: isLoading
              ? null
              : () {
                  context.go(AppRoutes.register);
                },
        ),
      ],
    );
  }
}
