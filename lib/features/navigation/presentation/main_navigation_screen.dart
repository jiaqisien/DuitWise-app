// This screen provides the main navigation and personal finance dashboard.

import 'package:duitwise/core/presentation/widgets/responsive_amount_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';

import '../../../app/router.dart';
import '../../../app/app_colours.dart';
import '../../../app/app_styles.dart';
import '../../notifications/presentation/screens/notifications_screen.dart';
import '../../../core/domain/value_objects/money.dart';
import '../../authentication/application/authentication_providers.dart';
import '../../authentication/presentation/profile_screen.dart';
import '../../personal_transactions/application/personal_transaction_providers.dart';
import '../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../groups/presentation/screens/groups_screen.dart';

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
    GroupsScreen(
      onBack: () {
        setState(() {
          _selectedIndex = 0;
        });
      },
    ),
    NotificationsScreen(
      onBack: () {
        setState(() {
          _selectedIndex = 0;
        });
      },
    ),
    ProfileScreen(
      onBack: () {
        setState(() {
          _selectedIndex = 0;
        });
      },
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        systemNavigationBarColor: AppColours.background,
        systemNavigationBarDividerColor: AppColours.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppColours.white,
        body: IndexedStack(index: _selectedIndex, children: _pages),
        bottomNavigationBar: _DuitWiseBottomNavigationBar(
          selectedIndex: _selectedIndex,
          onSelected: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
        ),
      ),
    );
  }
}

class _DuitWiseBottomNavigationBar extends StatelessWidget {
  const _DuitWiseBottomNavigationBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const List<_NavigationItem> _items = [
    _NavigationItem(
      label: 'Personal',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
    ),
    _NavigationItem(
      label: 'Groups',
      icon: Icons.groups_outlined,
      selectedIcon: Icons.groups,
    ),
    _NavigationItem(
      label: 'Notifications',
      icon: Icons.notifications_outlined,
      selectedIcon: Icons.notifications,
    ),
    _NavigationItem(
      label: 'Profile',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColours.background,
      elevation: 0,
      child: SafeArea(
        top: false,
        child: ColoredBox(
          color: AppColours.background,
          child: SizedBox(
            height: 92,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / _items.length;
                final selectedCenter = itemWidth * (selectedIndex + 0.5);

                return Stack(
                  children: [
                    Positioned(
                      top: 15,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: CustomPaint(
                        painter: _NavigationBackgroundPainter(
                          selectedCenter: selectedCenter,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    Positioned.fill(
                      child: Row(
                        children: List.generate(_items.length, (index) {
                          final item = _items[index];
                          final isSelected = selectedIndex == index;

                          return Expanded(
                            child: InkWell(
                              onTap: () {
                                onSelected(index);
                              },
                              child: Column(
                                children: [
                                  SizedBox(
                                    height: 54,
                                    child: AnimatedAlign(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      curve: Curves.easeOut,
                                      alignment: isSelected
                                          ? Alignment.topCenter
                                          : Alignment.bottomCenter,
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        curve: Curves.easeOut,
                                        width: isSelected ? 48 : 28,
                                        height: isSelected ? 48 : 28,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppColours.signInYellow
                                              : Colors.transparent,
                                          shape: BoxShape.circle,
                                          border: isSelected
                                              ? Border.all(
                                                  color: AppColours.ink,
                                                  width: 1,
                                                )
                                              : null,
                                          boxShadow: isSelected
                                              ? const [
                                                  BoxShadow(
                                                    color: Color(0x30000000),
                                                    blurRadius: 3,
                                                    offset: Offset(0, 1),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        alignment: Alignment.center,
                                        child: Icon(
                                          isSelected
                                              ? item.selectedIcon
                                              : item.icon,
                                          color: AppColours.ink,
                                          size: isSelected ? 25 : 24,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    height: 24,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          item.label,
                                          maxLines: 1,
                                          style: const TextStyle(
                                            fontFamily: 'Farsan',
                                            fontSize: 18,
                                            color: AppColours.ink,
                                            letterSpacing: 0.5,
                                            height: 1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationBackgroundClipper extends CustomClipper<Path> {
  const _NavigationBackgroundClipper({required this.selectedCenter});

  final double selectedCenter;

  @override
  Path getClip(Size size) {
    const curveWidth = 43.0;
    const curveDepth = 38.0;

    return Path()
      ..moveTo(0, 0)
      ..lineTo(selectedCenter - curveWidth, 0)
      ..cubicTo(
        selectedCenter - 30,
        0,
        selectedCenter - 30,
        curveDepth,
        selectedCenter,
        curveDepth,
      )
      ..cubicTo(
        selectedCenter + 30,
        curveDepth,
        selectedCenter + 30,
        0,
        selectedCenter + curveWidth,
        0,
      )
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _NavigationBackgroundClipper oldClipper) {
    return oldClipper.selectedCenter != selectedCenter;
  }
}

class _NavigationBackgroundPainter extends CustomPainter {
  const _NavigationBackgroundPainter({required this.selectedCenter});

  final double selectedCenter;

  @override
  void paint(Canvas canvas, Size size) {
    const curveWidth = 43.0;
    const curveDepth = 38.0;

    final backgroundPath = _NavigationBackgroundClipper(
      selectedCenter: selectedCenter,
    ).getClip(size);

    final topEdgePath = Path()
      ..moveTo(0, 0)
      ..lineTo(selectedCenter - curveWidth, 0)
      ..cubicTo(
        selectedCenter - 30,
        0,
        selectedCenter - 30,
        curveDepth,
        selectedCenter,
        curveDepth,
      )
      ..cubicTo(
        selectedCenter + 30,
        curveDepth,
        selectedCenter + 30,
        0,
        selectedCenter + curveWidth,
        0,
      )
      ..lineTo(size.width, 0);

    canvas.drawPath(
      backgroundPath,
      Paint()
        ..color = AppColours.background
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      topEdgePath,
      Paint()
        ..color = AppColours.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _NavigationBackgroundPainter oldDelegate) {
    return oldDelegate.selectedCenter != selectedCenter;
  }
}

class _NavigationItem {
  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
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
            padding: const EdgeInsets.fromLTRB(25, 42, 25, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      context.push(
                        AppRoutes.addPersonalTransaction,
                        extra: PersonalTransactionType.expense,
                      );
                    },
                    style: AppStyles.successActionButton,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add transaction'),
                  ),
                ),
                const SizedBox(height: 28),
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
                        title: 'Personal transactions',
                        icon: Icons.receipt_long_outlined,
                        backgroundColour: AppColours.paleYellow,
                        onTap: () {
                          context.push(AppRoutes.personalTransactions);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FeatureCard(
                        title: 'Budget management',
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
                        icon: Icons.event_repeat_outlined,
                        backgroundColour: AppColours.white,
                        onTap: () {
                          context.push(AppRoutes.recurringExpenses);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FeatureCard(
                        title: 'Spending Reports',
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
              child: ClipRect(
                child: Align(
                  alignment: Alignment.center,
                  heightFactor: 0.45,
                  child: Image.asset(
                    'assets/images/DuitWise.png',
                    height: 80,
                    fit: BoxFit.contain,
                  ),
                ),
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
            top: topPadding + 123,
            left: 40,
            width: 200,
            child: const Text(
              'SMALL STEPS,\nBRIGHTER TOMORROWS',
              softWrap: true,
              style: TextStyle(
                color: AppColours.ink,
                fontSize: 18,
                letterSpacing: 0.8,
                height: 1.05,
              ),
            ),
          ),
          Positioned(
            top: topPadding + 30,
            right: 2,
            child: Image.asset(
              'assets/images/home_mascot.png',
              width: 155,
              height: 165,
              fit: BoxFit.contain,
            ),
          ),
          Positioned(
            top: topPadding + 180,
            left: 25,
            right: 25,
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
            color: AppColours.signInYellow,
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
                style: const TextStyle(
                  color: AppColours.ink,
                  fontSize: 25,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.title,
    required this.icon,
    required this.backgroundColour,
    required this.onTap,
  });

  final String title;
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
                constraints: const BoxConstraints(minHeight: 120),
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
