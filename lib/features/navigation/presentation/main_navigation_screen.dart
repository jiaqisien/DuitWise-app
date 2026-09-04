import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../authentication/application/authentication_controller.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  static const _pages = [
    _PersonalPage(),
    _GroupsPage(),
    _NotificationsPage(),
    _ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DuitWise')),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Personal',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Groups',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Notifications',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _PersonalPage extends StatelessWidget {
  const _PersonalPage();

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
        Text(
          'Personal overview',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Manage and review your personal financial records.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        const _PersonalSummary(),
        const SizedBox(height: 24),
        Text('Personal finance', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        _FeatureCard(
          title: 'Transactions',
          description: 'Record and review your income and expenses.',
          icon: Icons.receipt_long_outlined,
          onTap: () => context.push(AppRoutes.personalTransactions),
        ),
        _FeatureCard(
          title: 'Recurring expenses',
          description: 'Manage repeated payments and reminders.',
          icon: Icons.event_repeat_outlined,
          onTap: () => _showComingSoon(context, 'Recurring expense management'),
        ),
        _FeatureCard(
          title: 'Budgets',
          description: 'Set budgets and monitor your spending.',
          icon: Icons.pie_chart_outline,
          onTap: () => _showComingSoon(context, 'Budget management'),
        ),
        _FeatureCard(
          title: 'Financial reports',
          description: 'Review spending summaries and category totals.',
          icon: Icons.bar_chart_outlined,
          onTap: () => _showComingSoon(context, 'Personal financial reports'),
        ),
        _FeatureCard(
          title: 'Guided financial assistant',
          description: 'Select predefined questions about your finances.',
          icon: Icons.assistant_outlined,
          onTap: () => _showComingSoon(context, 'Guided financial assistant'),
        ),
      ],
    );
  }
}

class _PersonalSummary extends StatelessWidget {
  const _PersonalSummary();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Available balance',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text('RM 0.00', style: Theme.of(context).textTheme.headlineMedium),
            const Divider(height: 32),
            const Row(
              children: [
                Expanded(
                  child: _SummaryValue(
                    label: 'Income',
                    value: 'RM 0.00',
                    colour: Colors.green,
                  ),
                ),
                Expanded(
                  child: _SummaryValue(
                    label: 'Expenses',
                    value: 'RM 0.00',
                    colour: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({
    required this.label,
    required this.value,
    required this.colour,
  });

  final String label;
  final String value;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: colour),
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

class _NotificationsPage extends StatelessWidget {
  const _NotificationsPage();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Notifications', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Review reminders, budget alerts and group updates.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'You have no notifications.',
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
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(description),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
