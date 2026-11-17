import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/domain/constants/money_limits.dart';
import '../../../../core/domain/value_objects/money.dart';
import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../../../core/presentation/widgets/app_date_form_field.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../../core/presentation/widgets/receipt_form_panel.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';
import '../../application/group_expense_controller.dart';
import '../../application/group_providers.dart';
import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_member.dart';

class GroupExpenseFormScreen extends ConsumerStatefulWidget {
  const GroupExpenseFormScreen({required this.group, super.key});

  final ExpenseGroup group;

  @override
  ConsumerState<GroupExpenseFormScreen> createState() {
    return _GroupExpenseFormScreenState();
  }
}

class _GroupExpenseFormScreenState
    extends ConsumerState<GroupExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subtotalController = TextEditingController();
  final _taxController = TextEditingController();
  final _serviceChargeController = TextEditingController();
  final _noteController = TextEditingController();

  final Set<String> _selectedParticipantIds = {};

  String? _payerId;
  String? _participantError;
  DateTime _occurredAt = DateTime.now();

  @override
  void dispose() {
    _titleController.dispose();
    _subtotalController.dispose();
    _taxController.dispose();
    _serviceChargeController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int _parseAmount(String value) {
    return MoneyInputParser.parseToMinorUnits(value) ?? 0;
  }

  int get _subtotalMinor {
    return _parseAmount(_subtotalController.text);
  }

  int get _taxMinor {
    return _parseAmount(_taxController.text);
  }

  int get _serviceChargeMinor {
    return _parseAmount(_serviceChargeController.text);
  }

  int get _totalMinor {
    return _subtotalMinor + _taxMinor + _serviceChargeMinor;
  }

  String get _formattedTotal {
    return Money(
      minorUnits: _totalMinor,
      currency: widget.group.defaultCurrency,
    ).formatted;
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String? _validateTitle(String? value) {
    final title = value?.trim() ?? '';

    if (title.isEmpty) {
      return 'Enter an expense title.';
    }

    if (title.length > 100) {
      return 'The title cannot exceed 100 characters.';
    }

    return null;
  }

  String? _validateSubtotal(String? value) {
    final amountMinor = MoneyInputParser.parseToMinorUnits(value ?? '');

    if (amountMinor == null) {
      return 'Enter a valid amount with up to two decimal places.';
    }

    if (amountMinor <= 0) {
      return 'The amount must be greater than zero.';
    }

    if (amountMinor > MoneyLimits.maximumMinorUnits) {
      return 'The amount cannot exceed ${MoneyLimits.maximumFormatted}.';
    }

    return null;
  }

  String? _validateOptionalAmount(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return null;
    }

    final amountMinor = MoneyInputParser.parseToMinorUnits(input);

    if (amountMinor == null) {
      return 'Enter a valid amount with up to two decimal places.';
    }

    if (amountMinor < 0) {
      return 'The amount cannot be negative.';
    }

    if (amountMinor > MoneyLimits.maximumMinorUnits) {
      return 'The amount cannot exceed ${MoneyLimits.maximumFormatted}.';
    }

    return null;
  }

  String? _validatePayer(String? value) {
    if (value == null || value.isEmpty) {
      return 'Select the member who paid.';
    }

    return null;
  }

  Future<void> _selectDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (selectedDate == null) {
      return;
    }

    setState(() {
      _occurredAt = selectedDate;
    });
  }

  void _toggleParticipant(String userId, bool selected) {
    setState(() {
      if (selected) {
        _selectedParticipantIds.add(userId);
      } else {
        _selectedParticipantIds.remove(userId);
      }

      if (_selectedParticipantIds.isNotEmpty) {
        _participantError = null;
      }
    });
  }

  Future<void> _save() async {
    final formIsValid = _formKey.currentState?.validate() ?? false;
    final participantsAreValid = _selectedParticipantIds.isNotEmpty;

    if (!participantsAreValid) {
      setState(() {
        _participantError = 'Select at least one participant.';
      });
    }

    if (!formIsValid || !participantsAreValid) {
      return;
    }

    if (_totalMinor > MoneyLimits.maximumMinorUnits) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'The total cannot exceed ${MoneyLimits.maximumFormatted}.',
            style: const TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );

      return;
    }

    final payerId = _payerId;

    if (payerId == null) {
      return;
    }

    final succeeded = await ref
        .read(groupExpenseControllerProvider.notifier)
        .createManualExpense(
          groupId: widget.group.id,
          title: _titleController.text,
          payerId: payerId,
          participantIds: _selectedParticipantIds.toList(),
          subtotalMinor: _subtotalMinor,
          taxMinor: _taxMinor,
          serviceChargeMinor: _serviceChargeMinor,
          currency: widget.group.defaultCurrency,
          occurredAt: _occurredAt,
          note: _noteController.text,
        );

    if (!mounted) {
      return;
    }

    if (succeeded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Group expense saved successfully.',
            style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );

      Navigator.of(context).pop(true);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to save the group expense. Please try again.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final membersValue = ref.watch(groupMembersProvider(widget.group.id));
    final controllerState = ref.watch(groupExpenseControllerProvider);
    final isSaving = controllerState.isLoading;

    final activeMembers =
        membersValue.value
            ?.where((member) => member.status == GroupMemberStatus.active)
            .toList() ??
        const <GroupMember>[];

    final canSave =
        !isSaving && !membersValue.isLoading && !membersValue.hasError;

    return AppPageScaffold(
      title: 'Add group expense',
      onBack: () => Navigator.of(context).pop(),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 25, 24, 40),
          children: [
            ReceiptFormPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text(
                      'Expense details',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 23,
                        height: 1,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _titleController,
                      enabled: !isSaving,
                      maxLength: 100,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Expense title',
                      ),
                      validator: _validateTitle,
                    ),
                  ),
                  const SizedBox(height: 11),
                  AppDateFormField(
                    title: 'Expense date',
                    value: _formatDate(_occurredAt),
                    onTap: isSaving ? null : _selectDate,
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _subtotalController,
                      enabled: !isSaving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Expense amount',
                        prefixText: '${widget.group.defaultCurrency} ',
                      ),
                      validator: _validateSubtotal,
                      onChanged: (_) {
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _taxController,
                      enabled: !isSaving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Tax',
                        prefixText: '${widget.group.defaultCurrency} ',
                      ),
                      validator: _validateOptionalAmount,
                      onChanged: (_) {
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _serviceChargeController,
                      enabled: !isSaving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Service charge',
                        prefixText: '${widget.group.defaultCurrency} ',
                      ),
                      validator: _validateOptionalAmount,
                      onChanged: (_) {
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                  _TotalPreviewCard(
                    formattedTotal: _formattedTotal,
                    participantCount: _selectedParticipantIds.length,
                  ),
                  const SizedBox(height: 35),
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text(
                      'Split details',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 23,
                        height: 1,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<String>(
                      initialValue: _payerId,
                      isExpanded: true,
                      menuMaxHeight: 250,
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Paid by',
                      ),
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      items: activeMembers
                          .map(
                            (member) => DropdownMenuItem(
                              value: member.userId,
                              child: Text(
                                member.displayNameSnapshot,
                                softWrap: true,
                                style: const TextStyle(
                                  fontFamily: 'Farsan',
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      validator: _validatePayer,
                      onChanged: isSaving
                          ? null
                          : (value) {
                              setState(() {
                                _payerId = value;
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: 26),
                  _ParticipantSelectionCard(
                    members: activeMembers,
                    selectedParticipantIds: _selectedParticipantIds,
                    errorText: _participantError,
                    enabled: !isSaving,
                    onChanged: _toggleParticipant,
                  ),
                  if (membersValue.isLoading) ...[
                    const SizedBox(height: 14),
                    const Center(
                      child: CircularProgressIndicator(
                        color: AppColours.signInYellow,
                        strokeWidth: 3,
                      ),
                    ),
                  ],
                  if (membersValue.hasError) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Unable to load the group members.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.deleteRed,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        ref.invalidate(groupMembersProvider(widget.group.id));
                      },
                      style: AppStyles.neutralActionButton,
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Try again'),
                    ),
                  ],
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _noteController,
                      enabled: !isSaving,
                      maxLength: 500,
                      minLines: 2,
                      maxLines: 4,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Notes (optional)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  FilledButton.icon(
                    onPressed: canSave ? _save : null,
                    style: AppStyles.primaryActionButton,
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: AppColours.ink,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.save_outlined, size: 17),
                    label: Text(isSaving ? 'Saving...' : 'Save group expense'),
                  ),
                  const SizedBox(height: 26),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalPreviewCard extends StatelessWidget {
  const _TotalPreviewCard({
    required this.formattedTotal,
    required this.participantCount,
  });

  final String formattedTotal;
  final int participantCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 13, 18, 14),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.signInYellow,
        radius: 19,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.receipt_long_outlined,
              color: AppColours.ink,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Total expense',
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 19,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ResponsiveAmountText(
                amount: formattedTotal,
                maximumWidth: 130,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 21,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                participantCount == 0
                    ? 'No participants'
                    : '$participantCount participant${participantCount == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ParticipantSelectionCard extends StatelessWidget {
  const _ParticipantSelectionCard({
    required this.members,
    required this.selectedParticipantIds,
    required this.errorText,
    required this.enabled,
    required this.onChanged,
  });

  final List<GroupMember> members;
  final Set<String> selectedParticipantIds;
  final String? errorText;
  final bool enabled;
  final void Function(String userId, bool selected) onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColours.white,
      elevation: 4,
      shadowColor: const Color(0x40000000),
      shape: RoundedRectangleBorder(
        side: AppStyles.thinOutline,
        borderRadius: BorderRadius.circular(19),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(17, 13, 17, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Split between',
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 20,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Select everyone sharing this expense.',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          if (members.isEmpty)
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No active group members are available.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 18,
                ),
              ),
            )
          else
            for (var index = 0; index < members.length; index++) ...[
              CheckboxListTile(
                value: selectedParticipantIds.contains(members[index].userId),
                enabled: enabled,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColours.signInYellow,
                checkColor: AppColours.ink,
                side: const BorderSide(color: AppColours.ink, width: 1),
                title: Text(
                  members[index].displayNameSnapshot,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 18,
                    letterSpacing: 0.4,
                  ),
                ),
                subtitle: Text(
                  members[index].role == GroupMemberRole.owner
                      ? 'Group owner'
                      : 'Group member',
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 15,
                  ),
                ),
                onChanged: (selected) {
                  onChanged(members[index].userId, selected ?? false);
                },
              ),
              if (index != members.length - 1)
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 54,
                  color: AppColours.progressTrack,
                ),
            ],
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 8, 17, 13),
              child: Text(
                errorText!,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.deleteRed,
                  fontSize: 16,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
