// This screen displays the user profile and provides account settings.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_colours.dart';
import '../../../app/app_styles.dart';
import '../../../core/presentation/widgets/app_brand_header.dart';
import '../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../core/presentation/widgets/app_section_header.dart';
import '../application/authentication_controller.dart';
import '../application/authentication_providers.dart';
import '../domain/entities/user_profile.dart';
import '../../notifications/application/notification_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({required this.onBack, super.key});

  final VoidCallback onBack;

  Future<void> _editProfile(BuildContext context, UserProfile profile) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return _EditProfileDialog(profile: profile);
      },
    );

    if (!context.mounted || updated != true) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your display name has been updated.')),
    );
  }

  Future<void> _resetPassword(
    BuildContext context,
    WidgetRef ref,
    String email,
  ) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Reset your password?',
      message: 'We will send a password reset link to $email.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Send reset link',
      destructive: false,
      confirmFirst: true,
      confirmButtonStyle: AppStyles.primaryActionButton,
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final succeeded = await ref
        .read(authenticationControllerProvider.notifier)
        .sendPasswordResetEmail(email: email);

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          succeeded
              ? 'A password reset link has been sent to $email.'
              : 'The reset link could not be sent. Please try again.',
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Sign out of DuitWise?',
      message: 'You will need to sign in again to access your account.',
      cancelLabel: 'Stay signed in',
      confirmLabel: 'Sign out',
      confirmButtonStyle: AppStyles.destructiveActionButton,
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser != null) {
      try {
        await ref
            .read(notificationControllerProvider.notifier)
            .unregisterCurrentDevice(ownerId: authenticatedUser.uid);
      } catch (error) {
        debugPrint('Device notification sign-out error: $error');
      }
    }

    final succeeded = await ref
        .read(authenticationControllerProvider.notifier)
        .signOut();

    if (!context.mounted || succeeded) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unable to sign out. Please try again.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(currentUserProfileProvider);
    final authenticationAction = ref.watch(authenticationControllerProvider);

    return ColoredBox(
      color: AppColours.paleYellow,
      child: SafeArea(
        bottom: false,
        child: ColoredBox(
          color: AppColours.background,
          child: Column(
            children: [
              const AppBrandHeader(),
              AppSectionHeader(title: 'Profile', onBack: onBack),
              Expanded(
                child: profileState.when(
                  data: (profile) {
                    if (profile == null) {
                      return _ProfileMessage(
                        icon: Icons.person_off_outlined,
                        message: 'Your profile information is unavailable.',
                        onRetry: () {
                          ref.invalidate(currentUserProfileProvider);
                        },
                      );
                    }

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 34),
                      children: [
                        _ProfileIdentity(
                          profile: profile,
                          onEdit: authenticationAction.isLoading
                              ? null
                              : () => _editProfile(context, profile),
                        ),
                        const SizedBox(height: 30),
                        _AccountSettings(
                          currency: profile.baseCurrency,
                          onResetPassword: authenticationAction.isLoading
                              ? null
                              : () =>
                                    _resetPassword(context, ref, profile.email),
                        ),
                        const SizedBox(height: 30),
                        OutlinedButton.icon(
                          style: AppStyles.destructiveActionButton,
                          onPressed: authenticationAction.isLoading
                              ? null
                              : () => _signOut(context, ref),
                          icon: authenticationAction.isLoading
                              ? const SizedBox(
                                  width: 17,
                                  height: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColours.mutedText,
                                  ),
                                )
                              : const Icon(Icons.logout, size: 19),
                          label: Text(
                            authenticationAction.isLoading
                                ? 'Please wait...'
                                : 'Sign out',
                          ),
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppColours.signInYellow,
                    ),
                  ),
                  error: (_, _) => _ProfileMessage(
                    icon: Icons.cloud_off_outlined,
                    message: 'Your profile could not be loaded.',
                    onRetry: () {
                      ref.invalidate(currentUserProfileProvider);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileIdentity extends StatelessWidget {
  const _ProfileIdentity({required this.profile, required this.onEdit});

  final UserProfile profile;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppColours.signInYellow,
            shape: BoxShape.circle,
            border: Border.all(color: AppColours.ink, width: 1),
            boxShadow: const [AppStyles.gentleShadow],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/profile_icon.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(height: 13),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                profile.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 29,
                  height: 1,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: onEdit,
              tooltip: 'Edit display name',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              icon: const Icon(
                Icons.edit_outlined,
                color: AppColours.ink,
                size: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          profile.email,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.mutedText,
            fontSize: 18,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

class _AccountSettings extends StatelessWidget {
  const _AccountSettings({
    required this.currency,
    required this.onResetPassword,
  });

  final String currency;
  final VoidCallback? onResetPassword;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(height: 1, thickness: 1, color: AppColours.progressTrack),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 15),
          child: Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                color: AppColours.ink,
                size: 22,
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Text(
                  'Default currency',
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 20,
                    height: 1,
                  ),
                ),
              ),
              Text(
                currency,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 19,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColours.progressTrack),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onResetPassword,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 15),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_reset_outlined,
                    color: AppColours.ink,
                    size: 22,
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Reset password',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 20,
                        height: 1,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: AppColours.mutedText,
                    size: 23,
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColours.progressTrack),
      ],
    );
  }
}

class _EditProfileDialog extends ConsumerStatefulWidget {
  const _EditProfileDialog({required this.profile});

  final UserProfile profile;

  @override
  ConsumerState<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends ConsumerState<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _displayNameController;
  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    _displayNameController = TextEditingController(
      text: widget.profile.displayName,
    );
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    super.dispose();
  }

  String? _validateDisplayName(String? value) {
    final displayName = value?.trim() ?? '';

    if (displayName.length < 2) {
      return 'Enter at least 2 characters.';
    }

    if (displayName.length > 30) {
      return 'Enter no more than 30 characters.';
    }

    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _hasSubmitted = true;
    });

    final succeeded = await ref
        .read(authenticationControllerProvider.notifier)
        .updateDisplayName(
          uid: widget.profile.uid,
          displayName: _displayNameController.text,
        );

    if (!mounted) {
      return;
    }

    if (!succeeded) {
      final actionState = ref.read(authenticationControllerProvider);
      debugPrint('Update profile error: ${actionState.error}');

      if (actionState.stackTrace != null) {
        debugPrintStack(
          label: 'Update profile stack trace',
          stackTrace: actionState.stackTrace,
        );
      }

      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(authenticationControllerProvider);
    final isSaving = actionState.isLoading;
    final showError = _hasSubmitted && actionState.hasError;

    return Dialog(
      backgroundColor: AppColours.paleYellow,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 17, 22, 30),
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
                        'Edit profile',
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
                      onPressed: isSaving
                          ? null
                          : () {
                              Navigator.of(context).pop(false);
                            },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                AppFormFieldShadow(
                  child: TextFormField(
                    controller: _displayNameController,
                    enabled: !isSaving,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    maxLength: 30,
                    inputFormatters: [LengthLimitingTextInputFormatter(30)],
                    validator: _validateDisplayName,
                    onFieldSubmitted: (_) {
                      if (!isSaving) {
                        _save();
                      }
                    },
                    style: const TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.ink,
                      fontSize: 18,
                    ),
                    decoration: AppStyles.formFieldDecoration(
                      labelText: 'Display name',
                      suffixIcon: const Icon(
                        Icons.person_outline,
                        color: AppColours.ink,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                if (showError) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Your profile could not be updated. Please try again.',
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.deleteRed,
                      fontSize: 18,
                    ),
                  ),
                ],
                const SizedBox(height: 25),
                FilledButton.icon(
                  style: AppStyles.primaryActionButton,
                  onPressed: isSaving ? null : _save,
                  icon: isSaving
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            color: AppColours.ink,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 19),
                  label: Text(isSaving ? 'Saving...' : 'Save changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileMessage extends StatelessWidget {
  const _ProfileMessage({
    required this.icon,
    required this.message,
    required this.onRetry,
  });

  final IconData icon;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColours.mutedText, size: 42),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.mutedText,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              style: AppStyles.neutralActionButton,
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
