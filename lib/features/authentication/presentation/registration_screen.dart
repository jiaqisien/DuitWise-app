// This screen collects and validates the details needed to register an account.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../application/authentication_controller.dart';
import 'widgets/auth_form_field.dart';
import 'widgets/auth_page_layout.dart';
import 'widgets/auth_primary_button.dart';

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() {
    return _RegistrationScreenState();
  }
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirmedPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Name is required';
    }

    if (name.length < 2) {
      return 'Name must contain at least 2 characters';
    }

    if (name.length > 30) {
      return 'Name must not exceed 30 characters';
    }

    return null;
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

    if (value.length < 6) {
      return 'Password must contain at least 6 characters';
    }

    return null;
  }

  String? _validateConfirmedPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }

    return null;
  }

  Future<void> _submitRegistration() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final succeeded = await ref
        .read(authenticationControllerProvider.notifier)
        .register(
          name: _nameController.text,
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
          'Unable to create the account. Check your information and try again.',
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
      title: 'Create your account',
      titleFontSize: 27,
      curveHeight: 6,
      rotationAmount: 0.06,
      characterSpacing: 0.2,
      mascotAsset: 'assets/images/register_mascot.png',
      mascotHeight: 135,
      mascotHeightFactor: 1,
      mascotBottomSpacing: 0,
      mascotVerticalOffset: 1,
      children: [
        AuthFormField(
          controller: _nameController,
          hintText: 'Name',
          prefixIcon: Icons.person_outline,
          enabled: !isLoading,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          inputFormatters: [LengthLimitingTextInputFormatter(30)],
          maxLength: 30,
          validator: _validateName,
        ),
        const SizedBox(height: 6),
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
          textInputAction: TextInputAction.next,
          validator: _validatePassword,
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
        const SizedBox(height: 26),
        AuthFormField(
          controller: _confirmPasswordController,
          hintText: 'Confirm Password',
          prefixIcon: Icons.lock_outline,
          enabled: !isLoading,
          obscureText: _hideConfirmedPassword,
          textInputAction: TextInputAction.done,
          validator: _validateConfirmedPassword,
          onFieldSubmitted: (_) {
            if (!isLoading) {
              _submitRegistration();
            }
          },
          suffixIcon: IconButton(
            tooltip: _hideConfirmedPassword ? 'Show password' : 'Hide password',
            onPressed: isLoading
                ? null
                : () {
                    setState(() {
                      _hideConfirmedPassword = !_hideConfirmedPassword;
                    });
                  },
            icon: Icon(
              _hideConfirmedPassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
        const SizedBox(height: 40),
        AuthPrimaryButton(
          label: 'Create Account',
          isLoading: isLoading,
          height: 37,
          progressSize: 18,
          onPressed: _submitRegistration,
        ),
        const SizedBox(height: 15),
        AuthNavigationLink(
          text: 'Already have an account? Sign In',
          onPressed: isLoading
              ? null
              : () {
                  context.go(AppRoutes.login);
                },
        ),
      ],
    );
  }
}
