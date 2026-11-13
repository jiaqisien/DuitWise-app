import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';

import '../../../../app/router.dart';
import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/widgets/app_brand_header.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../application/group_controller.dart';
import '../../application/group_providers.dart';
import '../../domain/entities/expense_group.dart';
import '../../application/group_invitation_controller.dart';
import '../../../../core/presentation/widgets/app_section_header.dart';

class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({required this.onBack, super.key});

  final VoidCallback onBack;

  Future<void> _showCreateGroupDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _CreateGroupDialog(
          onCreate: (groupName) async {
            final created = await ref
                .read(groupControllerProvider.notifier)
                .createGroup(name: groupName);

            if (!dialogContext.mounted) {
              return;
            }

            if (created) {
              Navigator.of(dialogContext).pop();

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Group created successfully.',
                    style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
                  ),
                ),
              );
            }
          },
        );
      },
    );
  }

  Future<void> _showJoinGroupDialog(BuildContext context, WidgetRef ref) async {
    ref.read(groupInvitationControllerProvider.notifier).clearState();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return const _JoinGroupDialog();
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsValue = ref.watch(userGroupsProvider);

    return ColoredBox(
      color: AppColours.background,
      child: SafeArea(
        child: Column(
          children: [
            const AppBrandHeader(),
            AppSectionHeader(title: 'Groups', onBack: onBack),
            Expanded(
              child: RefreshIndicator(
                color: AppColours.ink,
                backgroundColor: AppColours.signInYellow,
                onRefresh: () async {
                  ref.invalidate(userGroupsProvider);
                  await ref.read(userGroupsProvider.future);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
                  children: [
                    const _Introduction(),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: AppStyles.primaryActionButton,
                            onPressed: () {
                              _showCreateGroupDialog(context, ref);
                            },
                            icon: const Icon(
                              Icons.group_add_outlined,
                              size: 19,
                            ),
                            label: const Text('Create group'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: AppStyles.neutralActionButton,
                            onPressed: () {
                              _showJoinGroupDialog(context, ref);
                            },
                            icon: const Icon(Icons.link_rounded, size: 19),
                            label: const Text('Join group'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      'Your groups',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 24,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: groupsValue.when(
                        loading: () => const _LoadingGroups(),
                        error: (error, stackTrace) {
                          debugPrint('Group loading error: $error');
                          debugPrintStack(
                            label: 'Group loading stack trace',
                            stackTrace: stackTrace,
                          );

                          return _GroupError(
                            onRetry: () {
                              ref.invalidate(userGroupsProvider);
                            },
                          );
                        },
                        data: (groups) {
                          if (groups.isEmpty) {
                            return const _EmptyGroups();
                          }

                          return Column(
                            key: ValueKey(
                              groups.map((group) => group.id).join(),
                            ),
                            children: [
                              for (
                                var index = 0;
                                index < groups.length;
                                index++
                              ) ...[
                                _AnimatedGroupCard(
                                  index: index,
                                  group: groups[index],
                                  onPressed: () {
                                    context.push(
                                      AppRoutes.groupDetails,
                                      extra: groups[index],
                                    );
                                  },
                                ),
                                if (index != groups.length - 1)
                                  const SizedBox(height: 16),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Share expenses together',
          style: TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.ink,
            fontSize: 27,
            letterSpacing: 0.5,
          ),
        ),
        SizedBox(height: 3),
        Text(
          'Create a group or join your friends to manage shared expenses.',
          softWrap: true,
          style: TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.mutedText,
            fontSize: 20,
            height: 1.2,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

class _AnimatedGroupCard extends StatelessWidget {
  const _AnimatedGroupCard({
    required this.index,
    required this.group,
    required this.onPressed,
  });

  final int index;
  final ExpenseGroup group;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final animationDuration = Duration(
      milliseconds: 300 + (index * 70).clamp(0, 350),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: animationDuration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)),
            child: child,
          ),
        );
      },
      child: _GroupCard(group: group, onPressed: onPressed),
    );
  }
}

class _GroupCard extends StatefulWidget {
  const _GroupCard({required this.group, required this.onPressed});

  final ExpenseGroup group;
  final VoidCallback onPressed;

  @override
  State<_GroupCard> createState() => _GroupCardState();
}

class _GroupCardState extends State<_GroupCard> {
  var _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _isPressed ? 0.98 : 1,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Container(
        constraints: const BoxConstraints(minHeight: 96),
        decoration: AppStyles.outlinedSurface(
          color: AppColours.white,
          radius: 19,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(19),
            onHighlightChanged: (isPressed) {
              setState(() {
                _isPressed = isPressed;
              });
            },
            onTap: widget.onPressed,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Row(
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: AppColours.paleYellow,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.groups_rounded,
                        color: AppColours.ink,
                        size: 25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.group.name,
                          softWrap: true,
                          style: const TextStyle(
                            fontFamily: 'Farsan',
                            color: AppColours.ink,
                            fontSize: 22,
                            height: 1,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            const Icon(
                              Icons.payments_outlined,
                              color: AppColours.mutedText,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                '${widget.group.defaultCurrency} shared expenses',
                                softWrap: true,
                                style: const TextStyle(
                                  fontFamily: 'Farsan',
                                  color: AppColours.mutedText,
                                  fontSize: 18,
                                  height: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColours.healthyGreen.withValues(
                            alpha: 0.12,
                          ),
                          border: Border.all(
                            color: AppColours.activeGreen,
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Active',
                          style: TextStyle(
                            fontFamily: 'Farsan',
                            color: AppColours.activeGreen,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColours.ink,
                        size: 23,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyGroups extends StatelessWidget {
  const _EmptyGroups();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: const ValueKey('empty-groups'),
      tween: Tween<double>(begin: 0.9, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(opacity: value.clamp(0, 1), child: child),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 27),
        decoration: AppStyles.outlinedSurface(color: AppColours.paleYellow),
        child: const Column(
          children: [
            Icon(Icons.groups_outlined, color: AppColours.ink, size: 45),
            SizedBox(height: 8),
            Text(
              'No groups yet',
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 24,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Create your first group or join one using an invitation code.',
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.mutedText,
                fontSize: 20,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingGroups extends StatelessWidget {
  const _LoadingGroups();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      key: ValueKey('loading-groups'),
      height: 130,
      child: Center(
        child: CircularProgressIndicator(
          color: AppColours.signInYellow,
          strokeWidth: 3,
        ),
      ),
    );
  }
}

class _GroupError extends StatelessWidget {
  const _GroupError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('group-error'),
      padding: const EdgeInsets.all(22),
      decoration: AppStyles.outlinedSurface(color: AppColours.paleYellow),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColours.deleteRed,
            size: 38,
          ),
          const SizedBox(height: 9),
          const Text(
            'Unable to load your groups.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 15),
          OutlinedButton.icon(
            style: AppStyles.neutralActionButton,
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 19),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _CreateGroupDialog extends ConsumerStatefulWidget {
  const _CreateGroupDialog({required this.onCreate});

  final Future<void> Function(String groupName) onCreate;

  @override
  ConsumerState<_CreateGroupDialog> createState() {
    return _CreateGroupDialogState();
  }
}

class _CreateGroupDialogState extends ConsumerState<_CreateGroupDialog> {
  final TextEditingController _groupNameController = TextEditingController();

  String? _errorText;

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final groupName = _groupNameController.text.trim();

    if (groupName.isEmpty) {
      setState(() {
        _errorText = 'Please enter a group name.';
      });

      return;
    }

    setState(() {
      _errorText = null;
    });

    await widget.onCreate(groupName);
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(groupControllerProvider);

    final isCreating = controllerState.isLoading;

    if (controllerState.hasError) {
      debugPrint('Create group error: ${controllerState.error}');

      debugPrintStack(
        label: 'Create group stack trace',
        stackTrace: controllerState.stackTrace,
      );
    }

    return Dialog(
      backgroundColor: AppColours.paleYellow,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 17, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Create a group',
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
                    onPressed: isCreating
                        ? null
                        : () {
                            Navigator.of(context).pop();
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
                'Enter a clear shared expense group name.',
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
                child: TextField(
                  controller: _groupNameController,
                  enabled: !isCreating,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) {
                    if (_errorText != null) {
                      setState(() {
                        _errorText = null;
                      });
                    }
                  },
                  onSubmitted: (_) {
                    if (!isCreating) {
                      _submit();
                    }
                  },
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 18,
                  ),
                  decoration: AppStyles.formFieldDecoration(
                    labelText: 'Group name',
                  ).copyWith(errorText: _errorText),
                ),
              ),
              if (controllerState.hasError) ...[
                const SizedBox(height: 12),
                const Text(
                  'The group could not be created. Please try again.',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.deleteRed,
                    fontSize: 18,
                  ),
                ),
              ],
              const SizedBox(height: 30),
              FilledButton.icon(
                style: AppStyles.primaryActionButton,
                onPressed: isCreating ? null : _submit,
                icon: isCreating
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          color: AppColours.ink,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.group_add_outlined, size: 19),
                label: Text(isCreating ? 'Creating...' : 'Create group'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _JoinGroupDialog extends ConsumerStatefulWidget {
  const _JoinGroupDialog();

  @override
  ConsumerState<_JoinGroupDialog> createState() {
    return _JoinGroupDialogState();
  }
}

class _JoinGroupDialogState extends ConsumerState<_JoinGroupDialog> {
  final TextEditingController _codeController = TextEditingController();

  String? _errorText;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _joinGroup() async {
    final enteredCode = _codeController.text.trim();
    final compactCode = enteredCode.replaceAll(RegExp(r'[\s-]'), '');

    if (compactCode.length != 8) {
      setState(() {
        _errorText = 'Enter a valid eight-character code.';
      });

      return;
    }

    setState(() {
      _errorText = null;
    });

    final result = await ref
        .read(groupInvitationControllerProvider.notifier)
        .acceptInvitation(code: enteredCode);

    if (!mounted || result == null) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);

    Navigator.of(context).pop();

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.alreadyMember
              ? 'You are already a member of this group.'
              : 'You joined the group successfully.',
          style: const TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invitationState = ref.watch(groupInvitationControllerProvider);

    final isJoining = invitationState.isLoading;

    if (invitationState.hasError) {
      debugPrint('Join group error: ${invitationState.error}');

      debugPrintStack(
        label: 'Join group stack trace',
        stackTrace: invitationState.stackTrace,
      );
    }

    return Dialog(
      backgroundColor: AppColours.paleYellow,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 17, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Join a group',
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
                    onPressed: isJoining
                        ? null
                        : () {
                            Navigator.of(context).pop();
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
                'Enter the invitation code shared by the group owner.',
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
                child: TextField(
                  controller: _codeController,
                  enabled: !isJoining,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')),
                    LengthLimitingTextInputFormatter(9),
                  ],
                  onChanged: (_) {
                    if (_errorText != null) {
                      setState(() {
                        _errorText = null;
                      });
                    }
                  },
                  onSubmitted: (_) {
                    if (!isJoining) {
                      _joinGroup();
                    }
                  },
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 20,
                    letterSpacing: 2,
                  ),
                  decoration: AppStyles.formFieldDecoration(
                    labelText: 'Invitation code',
                  ).copyWith(hintText: 'ABCD-1234', errorText: _errorText),
                ),
              ),
              if (invitationState.hasError) ...[
                const SizedBox(height: 14),
                const Text(
                  'Unable to join the group. Check the code and try again.',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.deleteRed,
                    fontSize: 18,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: isJoining ? null : _joinGroup,
                style: AppStyles.primaryActionButton,
                icon: isJoining
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          color: AppColours.ink,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.group_add_outlined, size: 18),
                label: Text(isJoining ? 'Joining...' : 'Join group'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
