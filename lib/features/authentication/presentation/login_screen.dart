// This screen lets users sign in and request a password reset.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_colours.dart';
import '../../../app/app_styles.dart';
import '../../../app/router.dart';
import '../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../application/authentication_controller.dart';
import 'widgets/auth_form_field.dart';
import 'widgets/auth_page_layout.dart';
import 'widgets/auth_primary_button.dart';

String? _validateEmailAddress(String? value) {
  final email = value?.trim() ?? '';

  if (email.isEmpty) {
    return 'Email is required';
  }

  if (!email.contains('@') || !email.contains('.')) {
    return 'Enter a valid email address';
  }

  return null;
}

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

  Future<void> _showForgotPasswordDialog() async {
    FocusScope.of(context).unfocus();

    final sent = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _ForgotPasswordDialog(initialEmail: _emailController.text);
      },
    );

    if (!mounted || sent != true) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'If an account exists for this email, a password reset link has been sent.',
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
      topSpacing: 28,
      mascotHeight: 140,
      mascotHeightFactor: 1,
      mascotBottomSpacing: 0,
      mascotVerticalOffset: 16,
      children: [
        AuthFormField(
          controller: _emailController,
          hintText: 'Email',
          prefixIcon: Icons.email_outlined,
          enabled: !isLoading,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          validator: _validateEmailAddress,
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
        const SizedBox(height: 5),
        Align(
          alignment: Alignment.centerRight,
          child: AuthNavigationLink(
            text: 'Forgot password?',
            onPressed: isLoading ? null : _showForgotPasswordDialog,
          ),
        ),
        const SizedBox(height: 20),
        AuthPrimaryButton(
          label: 'Sign In',
          isLoading: isLoading,
          height: 37,
          progressSize: 18,
          onPressed: _submitLogin,
        ),
        const SizedBox(height: 15),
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

class _ForgotPasswordDialog extends ConsumerStatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  ConsumerState<_ForgotPasswordDialog> createState() {
    return _ForgotPasswordDialogState();
  }
}

class _ForgotPasswordDialogState extends ConsumerState<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetEmail() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _hasSubmitted = true;
    });

    final succeeded = await ref
        .read(authenticationControllerProvider.notifier)
        .sendPasswordResetEmail(email: _emailController.text);

    if (!mounted) {
      return;
    }

    if (succeeded) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(authenticationControllerProvider);
    final isSending = controllerState.isLoading;
    final showError = _hasSubmitted && controllerState.hasError;

    return Dialog(
      backgroundColor: AppColours.paleYellow,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 17, 22, 34),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Reset your password',
                        style: TextStyle(
                          fontFamily: 'Farsan',
                          color: AppColours.ink,
                          fontSize: 28,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Close',
                      onPressed: isSending
                          ? null
                          : () {
                              Navigator.of(context).pop(false);
                            },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColours.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Enter the email linked to your DuitWise account. We will send you a secure reset link.',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 18,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 25),
                AppFormFieldShadow(
                  child: TextFormField(
                    controller: _emailController,
                    enabled: !isSending,
                    autofocus: widget.initialEmail.trim().isEmpty,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    validator: _validateEmailAddress,
                    onFieldSubmitted: (_) {
                      if (!isSending) {
                        _sendResetEmail();
                      }
                    },
                    style: const TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.ink,
                      fontSize: 18,
                      letterSpacing: 0.5,
                    ),
                    decoration: AppStyles.formFieldDecoration(
                      labelText: 'Email address',
                      suffixIcon: const Icon(
                        Icons.email_outlined,
                        color: AppColours.ink,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                if (showError) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'The reset email could not be sent. Check your connection and try again.',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.deleteRed,
                      fontSize: 18,
                      height: 1.2,
                    ),
                  ),
                ],
                const SizedBox(height: 30),
                FilledButton.icon(
                  style: AppStyles.primaryActionButton,
                  onPressed: isSending ? null : _sendResetEmail,
                  icon: isSending
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            color: AppColours.ink,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.mark_email_read_outlined, size: 19),
                  label: Text(isSending ? 'Sending...' : 'Send reset link'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
