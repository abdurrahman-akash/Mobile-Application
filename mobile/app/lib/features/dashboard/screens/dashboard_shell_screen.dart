import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_mode_notifier.dart';
import '../../auth/providers/auth_providers.dart';
import '../../budgets/screens/budgets_screen.dart';
import '../../categories/screens/categories_screen.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../income/screens/income_screen.dart';
import '../domain/entities/dashboard_analytics.dart';
import '../providers/dashboard_providers.dart';

const int _homeTabIndex = 0;
const int _expensesTabIndex = 1;
const int _categoriesTabIndex = 2;
const int _incomeTabIndex = 3;
const int _budgetsTabIndex = 4;

class DashboardShellScreen extends ConsumerStatefulWidget {
  const DashboardShellScreen({super.key, required this.onLoggedOut});

  final VoidCallback onLoggedOut;

  @override
  ConsumerState<DashboardShellScreen> createState() =>
      _DashboardShellScreenState();
}

class _DashboardShellScreenState extends ConsumerState<DashboardShellScreen> {
  int _selectedIndex = _homeTabIndex;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(
        onNavigate: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
      const ExpensesScreen(),
      const CategoriesScreen(),
      const IncomeScreen(),
      const BudgetsScreen(),
      const _AnalyticsTab(),
      _SettingsTab(onLoggedOut: widget.onLoggedOut),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.money_off_outlined),
            selectedIcon: Icon(Icons.money_off_rounded),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category_rounded),
            label: 'Categories',
          ),
          NavigationDestination(
            icon: Icon(Icons.payments_outlined),
            selectedIcon: Icon(Icons.payments_rounded),
            label: 'Income',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings_rounded),
            label: 'Budgets',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends ConsumerWidget {
  const _HomeTab({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final overview = ref.watch(dashboardOverviewProvider);

    return overview.when(
      data: (data) {
        final rate = data.currencyRate.rate;
        final netBdt = data.summary.netSaving * rate;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF6F4AE7), Color(0xFF875FF7)],
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          height: 36,
                          width: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.currency_exchange_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'PayPilot',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        const CircleAvatar(
                          radius: 17,
                          backgroundColor: Colors.white24,
                          child: Icon(Icons.person, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Available Balance',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatBdt(netBdt),
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Rate: 1 USD = ${data.currencyRate.rate.toStringAsFixed(2)} BDT',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8B400),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.money_off_rounded,
                        label: 'Expense',
                        onTap: () => onNavigate(_expensesTabIndex),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.category_rounded,
                        label: 'Category',
                        onTap: () => onNavigate(_categoriesTabIndex),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.south_rounded,
                        label: 'Income',
                        onTap: () => onNavigate(_incomeTabIndex),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Quick Actions',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.count(
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.92,
                children: [
                  _QuickTile(
                    icon: Icons.money_off_csred_rounded,
                    label: 'Expenses',
                    onTap: () => onNavigate(_expensesTabIndex),
                  ),
                  _QuickTile(
                    icon: Icons.category_rounded,
                    label: 'Categories',
                    onTap: () => onNavigate(_categoriesTabIndex),
                  ),
                  _QuickTile(
                    icon: Icons.south_rounded,
                    label: 'Income',
                    onTap: () => onNavigate(_incomeTabIndex),
                  ),
                  _QuickTile(
                    icon: Icons.savings_rounded,
                    label: 'Budgets',
                    onTap: () => onNavigate(_budgetsTabIndex),
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Text(
                      'Recent Activity',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final item = _transactionItems[index];
                final convertedAmount = item.amount * rate;
                final positive = convertedAmount >= 0;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: Container(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: item.tint.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(item.icon, color: item.tint),
                  ),
                  title: Text(
                    item.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(item.subtitle),
                  trailing: Text(
                    '${positive ? '+' : '-'}${_formatBdt(convertedAmount.abs())}',
                    style: TextStyle(
                      color: positive
                          ? const Color(0xFF00A36C)
                          : const Color(0xFFE23C3C),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              }, childCount: _transactionItems.length),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _DashboardErrorState(
        message: error.toString(),
        onRetry: () => ref.invalidate(dashboardOverviewProvider),
      ),
    );
  }
}

class _AnalyticsTab extends ConsumerWidget {
  const _AnalyticsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final overview = ref.watch(dashboardOverviewProvider);

    return overview.when(
      data: (data) {
        final rate = data.currencyRate.rate;
        final income = data.summary.totalIncome * rate;
        final expense = data.summary.totalExpense * rate;
        final monthly = data.monthly;
        final nets = monthly.map((item) => item.netSaving).toList(growable: false);
        final avgNet =
            nets.isEmpty ? 0.0 : nets.reduce((a, b) => a + b) / nets.length;

        MonthlyPoint? bestMonth;
        MonthlyPoint? worstMonth;

        for (final item in monthly) {
          if (bestMonth == null || item.netSaving > bestMonth.netSaving) {
            bestMonth = item;
          }
          if (worstMonth == null || item.netSaving < worstMonth.netSaving) {
            worstMonth = item;
          }
        }

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            children: [
              Text(
                'Analytics',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      title: 'Income',
                      value: _formatBdt(income),
                      tint: const Color(0xFF00A36C),
                      icon: Icons.arrow_downward_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      title: 'Expense',
                      value: _formatBdt(expense),
                      tint: const Color(0xFFE23C3C),
                      icon: Icons.arrow_upward_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Statistic Overview',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _DualBarChart(monthly: monthly, rate: rate),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _InfoMetric(
                      label: 'Best Month',
                      value: _formatBdt((bestMonth?.netSaving ?? 0) * rate),
                      note: bestMonth == null
                          ? 'No data'
                          : _monthLabel(bestMonth.year, bestMonth.month),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _InfoMetric(
                      label: 'Avg Net Saving',
                      value: _formatBdt(avgNet * rate),
                      note: 'Last ${monthly.length} month(s)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _InfoMetric(
                      label: 'Worst Month',
                      value: _formatBdt((worstMonth?.netSaving ?? 0) * rate),
                      note: worstMonth == null
                          ? 'No data'
                          : _monthLabel(worstMonth.year, worstMonth.month),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _InfoMetric(
                      label: 'Transactions',
                      value: data.summary.transactionCount.toString(),
                      note: 'Saving goals: ${data.summary.activeSavingGoals}',
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _DashboardErrorState(
        message: error.toString(),
        onRetry: () => ref.invalidate(dashboardOverviewProvider),
      ),
    );
  }
}

class _SettingsTab extends ConsumerWidget {
  const _SettingsTab({required this.onLoggedOut});

  final VoidCallback onLoggedOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          Text(
            'Settings',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Theme Mode',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    multiSelectionEnabled: false,
                    selected: <ThemeMode>{themeMode},
                    onSelectionChanged: (selection) {
                      final value = selection.first;
                      ref.read(themeModeProvider.notifier).setThemeMode(value);
                    },
                    segments: const [
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_rounded),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_rounded),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.settings_suggest_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('App info'),
              subtitle: const Text(
                'PayPilot helps you manage spending, budgets, and daily transactions.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: () async {
                try {
                  await ref.read(authRepositoryProvider).logout();
                } catch (_) {}
                onLoggedOut();
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Log Out'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE23C3C),
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.black.withValues(alpha: 0.08),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.tint,
    required this.icon,
  });

  final String title;
  final String value;
  final Color tint;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: tint, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title),
                Text(
                  value,
                  style: TextStyle(fontWeight: FontWeight.w800, color: tint),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DualBarChart extends StatelessWidget {
  const _DualBarChart({required this.monthly, required this.rate});

  final List<MonthlyPoint> monthly;
  final double rate;

  @override
  Widget build(BuildContext context) {
    if (monthly.isEmpty) {
      return const SizedBox(
        height: 160,
        child: Center(
          child: Text('No analytics data yet.'),
        ),
      );
    }

    final income = monthly
        .map((item) => item.income * rate)
        .toList(growable: false);
    final expense = monthly
        .map((item) => item.expense * rate)
        .toList(growable: false);
    final values = [...income, ...expense];
    final maxValue =
      values.reduce((a, b) => a > b ? a : b).clamp(1.0, double.infinity)
        as num;

    return SizedBox(
      height: 210,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(income.length, (index) {
          final incomeHeight = (income[index] / maxValue.toDouble()) * 130;
          final expenseHeight = (expense[index] / maxValue.toDouble()) * 130;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        width: 12,
                        height: incomeHeight,
                        decoration: BoxDecoration(
                          color: const Color(0xFF00A36C),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Container(
                        width: 12,
                        height: expenseHeight,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE23C3C),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('${monthly[index].month}/${monthly[index].year % 100}'),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _InfoMetric extends StatelessWidget {
  const _InfoMetric({
    required this.label,
    required this.value,
    required this.note,
  });

  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          const SizedBox(height: 2),
          Text(
            note,
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}

class _DashboardErrorState extends StatelessWidget {
  const _DashboardErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 38),
            const SizedBox(height: 12),
            Text(
              'Unable to load dashboard data',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatBdt(double amount) {
  return 'BDT ${amount.toStringAsFixed(2)}';
}

String _monthLabel(int year, int month) {
  return '$month/$year';
}

class _TransactionItem {
  const _TransactionItem({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.icon,
    required this.tint,
  });

  final String title;
  final String subtitle;
  final double amount;
  final IconData icon;
  final Color tint;
}

const _transactionItems = [
  _TransactionItem(
    title: 'Jordan Smith',
    subtitle: 'Preapproved payment completed',
    amount: 129.5,
    icon: Icons.arrow_circle_down_rounded,
    tint: Color(0xFF00A36C),
  ),
  _TransactionItem(
    title: 'Kitty Nguyen',
    subtitle: 'Bank transfer completed',
    amount: -89.25,
    icon: Icons.arrow_circle_up_rounded,
    tint: Color(0xFFE23C3C),
  ),
  _TransactionItem(
    title: 'Green Williamson',
    subtitle: 'Salary settlement',
    amount: 725.0,
    icon: Icons.account_balance_wallet_rounded,
    tint: Color(0xFF6F4AE7),
  ),
];
