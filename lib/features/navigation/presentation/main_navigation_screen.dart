import 'package:duitwise/core/presentation/widgets/responsive_amount_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../authentication/application/authentication_controller.dart';
import '../../../app/app_colours.dart';
import '../../notifications/presentation/screens/notifications_screen.dart';
import '../../../app/app_styles.dart';
import '../../../core/domain/value_objects/money.dart';
import '../../authentication/application/authentication_providers.dart';
import '../../personal_transactions/application/personal_transaction_providers.dart';
import '../../personal_transactions/domain/entities/personal_transaction_enums.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  @override
  void didUpdateWidget(covariant MainNavigationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initialIndex != widget.initialIndex) {
      _selectedIndex = widget.initialIndex;
    }
  }

  List<Widget> get _pages => [
    const _PersonalPage(),
    const _GroupsPage(),
    NotificationsScreen(onBack: () => setState(() => _selectedIndex = 0)),
    const _ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColours.white,
        indicatorColor: AppColours.signInYellow,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(
              Icons.account_balance_wallet_outlined,
              color: AppColours.ink,
            ),
            selectedIcon: Icon(
              Icons.account_balance_wallet,
              color: AppColours.ink,
            ),
            label: 'Personal',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined, color: AppColours.ink),
            selectedIcon: Icon(Icons.groups, color: AppColours.ink),
            label: 'Groups',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined, color: AppColours.ink),
            selectedIcon: Icon(Icons.notifications, color: AppColours.ink),
            label: 'Notifications',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, color: AppColours.ink),
            selectedIcon: Icon(Icons.person, color: AppColours.ink),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _PersonalPage extends ConsumerWidget {
  const _PersonalPage();

  String _formatBalance(int minorUnits) {
    if (minorUnits < 0) {
      return '-${Money(minorUnits: minorUnits.abs()).formatted}';
    }

    return Money(minorUnits: minorUnits).formatted;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authenticationState = ref.watch(authenticationStateProvider);
    final transactions = ref.watch(personalTransactionsProvider);

    final fullName = authenticationState.value?.displayName.trim() ?? '';
    final displayName = fullName.isEmpty
        ? 'DuitBuddy'
        : fullName.split(RegExp(r'\s+')).first;

    final balance = transactions.maybeWhen(
      data: (items) {
        var balanceMinor = 0;

        for (final transaction in items) {
          if (transaction.status != PersonalTransactionStatus.confirmed) {
            continue;
          }

          if (transaction.type == PersonalTransactionType.income) {
            balanceMinor += transaction.amount.minorUnits;
          } else {
            balanceMinor -= transaction.amount.minorUnits;
          }
        }

        return _formatBalance(balanceMinor);
      },
      orElse: () => 'RM 0.00',
    );

    return ColoredBox(
      color: AppColours.background,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _PersonalHeader(displayName: displayName, balance: balance),
          Padding(
            padding: const EdgeInsets.fromLTRB(33, 42, 33, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Explore your finances',
                  style: TextStyle(
                    color: AppColours.ink,
                    fontSize: 25,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _FeatureCard(
                        title: 'Transactions',
                        description: 'Record income and expenses',
                        icon: Icons.receipt_long_outlined,
                        backgroundColour: AppColours.paleYellow,
                        onTap: () {
                          context.push(AppRoutes.personalTransactions);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FeatureCard(
                        title: 'Budgets',
                        description: 'Plan your spending',
                        icon: Icons.pie_chart_outline,
                        backgroundColour: AppColours.white,
                        onTap: () {
                          context.push(AppRoutes.budgets);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _FeatureCard(
                        title: 'Recurring expenses',
                        description: 'Manage schedules',
                        icon: Icons.event_repeat_outlined,
                        backgroundColour: AppColours.white,
                        onTap: () {
                          context.push(AppRoutes.recurringExpenses);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FeatureCard(
                        title: 'Reports',
                        description: 'Explore insights',
                        icon: Icons.bar_chart,
                        backgroundColour: AppColours.paleYellow,
                        onTap: () {
                          context.push(AppRoutes.personalFinancialReports);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonalHeader extends StatelessWidget {
  const _PersonalHeader({required this.displayName, required this.balance});

  final String displayName;
  final String balance;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: topPadding + 260,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            height: topPadding + 225,
            color: AppColours.paleYellow,
          ),
          Positioned(
            top: topPadding + 12,
            left: 0,
            right: 0,
            child: Center(
              child: Image.asset(
                'assets/images/DuitWise.png',
                width: 110,
                height: 70,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: topPadding + 76,
            left: 40,
            right: 150,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Hi, $displayName!',
                maxLines: 1,
                style: const TextStyle(
                  color: AppColours.ink,
                  fontSize: 35,
                  letterSpacing: 1,
                  height: 1,
                ),
              ),
            ),
          ),
          Positioned(
            top: topPadding + 119,
            left: 40,
            width: 200,
            child: const Text(
              'SMALL STEPS,\nBRIGHTER TOMORROWS',
              softWrap: true,
              style: TextStyle(
                color: AppColours.ink,
                fontSize: 17,
                letterSpacing: 0.8,
                height: 1.05,
              ),
            ),
          ),
          Positioned(
            top: topPadding + 60,
            right: 27,
            child: Image.asset(
              'assets/images/home_mascot.png',
              width: 155,
              height: 140,
              fit: BoxFit.contain,
            ),
          ),
          Positioned(
            top: topPadding + 178,
            left: 33,
            right: 33,
            child: _PersonalSummary(balance: balance),
          ),
        ],
      ),
    );
  }
}

class _PersonalSummary extends StatelessWidget {
  const _PersonalSummary({required this.balance});

  final String balance;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 5,
          bottom: -5,
          left: 2,
          right: 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x30000000),
              borderRadius: BorderRadius.circular(23),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 74),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: AppStyles.yellowGradient,
            border: Border.all(color: AppColours.ink, width: 1),
            borderRadius: BorderRadius.circular(23),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Available balance',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColours.balanceText,
                  fontSize: 25,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              ResponsiveAmountText(
                amount: balance,
                maximumWidth: 280,
                alignment: Alignment.center,
                style: const TextStyle(color: AppColours.ink, fontSize: 25, letterSpacing: 0.8),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GroupsPage extends StatelessWidget {
  const _GroupsPage();

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature will be implemented in a later step.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('My groups', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Create, join and manage shared-expense groups.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _showComingSoon(context, 'Group creation'),
                icon: const Icon(Icons.group_add_outlined),
                label: const Text('Create Group'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () =>
                    _showComingSoon(context, 'Invitation acceptance'),
                icon: const Icon(Icons.link),
                label: const Text('Join Group'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'You have not joined any groups yet.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfilePage extends ConsumerWidget {
  const _ProfilePage();

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final succeeded = await ref
        .read(authenticationControllerProvider.notifier)
        .signOut();

    if (!context.mounted || succeeded) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unable to log out. Please try again.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authenticationAction = ref.watch(authenticationControllerProvider);
    final isLoading = authenticationAction.isLoading;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Profile', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 20),
        const Card(
          child: ListTile(
            leading: CircleAvatar(child: Icon(Icons.person)),
            title: Text('DuitWise User'),
            subtitle: Text('Profile information will appear here.'),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: isLoading ? null : () => _signOut(context, ref),
          icon: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.logout),
          label: Text(isLoading ? 'Logging out...' : 'Log Out'),
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.backgroundColour,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color backgroundColour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 5,
          bottom: -5,
          left: 2,
          right: 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x30000000),
              borderRadius: BorderRadius.circular(19),
            ),
          ),
        ),
        Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              color: backgroundColour,
              border: Border.all(color: AppColours.ink, width: 1),
              borderRadius: BorderRadius.circular(19),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(19),
              hoverColor: AppColours.signInYellow.withValues(alpha: 0.16),
              highlightColor: AppColours.signInYellow.withValues(alpha: 0.24),
              splashColor: AppColours.signInYellow.withValues(alpha: 0.30),
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 126),
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(10, 18, 10, 14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: AppColours.ink, size: 25),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: const TextStyle(
                        color: AppColours.ink,
                        fontSize: 20,
                        letterSpacing: 0.7,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: const TextStyle(
                        color: AppColours.mutedText,
                        fontSize: 15,
                        letterSpacing: 0.3,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
