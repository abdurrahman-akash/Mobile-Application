import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/budget_item.dart';
import '../providers/budgets_providers.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  bool _isMutating = false;

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(budgetModeFilterProvider);
    final rateAsync = ref.watch(budgetsRateProvider);
    final budgetsAsync = ref.watch(budgetsListProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (_isMutating) const LinearProgressIndicator(minHeight: 2),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Text(
                    'Budgets & Saving',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<BudgetMode>(
                multiSelectionEnabled: false,
                selected: <BudgetMode>{mode},
                onSelectionChanged: (selection) {
                  ref.read(budgetModeFilterProvider.notifier).state =
                      selection.first;
                },
                segments: const [
                  ButtonSegment<BudgetMode>(
                    value: BudgetMode.expense,
                    label: Text('Expense Budgets'),
                    icon: Icon(Icons.money_off_rounded),
                  ),
                  ButtonSegment<BudgetMode>(
                    value: BudgetMode.saving,
                    label: Text('Saving Goals'),
                    icon: Icon(Icons.savings_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: rateAsync.when(
                data: (rate) => budgetsAsync.when(
                  data: (budgets) => _BudgetsListView(
                    mode: mode,
                    budgets: budgets,
                    rate: rate,
                    onCreate: () => _openBudgetForm(),
                    onEdit: _openBudgetForm,
                    onDelete: _deleteBudget,
                    onViewSummary: _showSummary,
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) => _FeatureErrorState(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(budgetsListProvider),
                  ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _FeatureErrorState(
                  message: error.toString(),
                  onRetry: () => ref.invalidate(budgetsRateProvider),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'budgets_fab',
        onPressed: _isMutating ? null : () => _openBudgetForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
    );
  }

  Future<void> _openBudgetForm([BudgetItem? editing]) async {
    try {
      final mode = ref.read(budgetModeFilterProvider);
      final rate = await ref.read(budgetsRateProvider.future);
      final categories = await ref.read(expenseCategoriesProvider.future);

      if (!mounted) {
        return;
      }

      final result = await showDialog<_BudgetFormResult>(
        context: context,
        builder: (context) => _BudgetFormDialog(
          initial: editing,
          defaultMode: mode,
          rate: rate,
          categories: categories,
        ),
      );

      if (result == null) {
        return;
      }

      setState(() {
        _isMutating = true;
      });

      final amountUsd = result.amountBdt / rate;
      final source = ref.read(budgetsDataSourceProvider);

      if (editing == null) {
        await source.createBudget(
          mode: result.mode,
          name: result.name,
          amountUsd: amountUsd,
          periodStart: result.periodStart,
          periodEnd: result.periodEnd,
          categoryId: result.categoryId,
        );
      } else {
        await source.updateBudget(
          id: editing.id,
          mode: result.mode,
          name: result.name,
          amountUsd: amountUsd,
          periodStart: result.periodStart,
          periodEnd: result.periodEnd,
          categoryId: result.categoryId,
        );
      }

      ref.invalidate(budgetsListProvider);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(editing == null ? 'Budget created.' : 'Budget updated.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMutating = false;
        });
      }
    }
  }

  Future<void> _deleteBudget(BudgetItem item) async {
    final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete budget'),
            content: Text('Delete "${item.name}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!shouldDelete) {
      return;
    }

    try {
      setState(() {
        _isMutating = true;
      });

      await ref.read(budgetsDataSourceProvider).deleteBudget(item.id);
      ref.invalidate(budgetsListProvider);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Budget deleted.')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMutating = false;
        });
      }
    }
  }

  Future<void> _showSummary(BudgetItem item) async {
    try {
      final rate = await ref.read(budgetsRateProvider.future);
      final summary = await ref.read(budgetsDataSourceProvider).getBudgetSummary(
            item.id,
          );

      if (!mounted) {
        return;
      }

      showDialog<void>(
        context: context,
        builder: (context) {
          final values = summary.values;
          if (summary.mode == BudgetMode.saving) {
            final netSaved = _toDouble(values['netSaved']) * rate;
            final remainingTarget = _toDouble(values['remainingTarget']) * rate;
            final progress = _toDouble(values['progressPercent']);
            return AlertDialog(
              title: Text('${item.name} Summary'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Net Saved: ${_formatBdt(netSaved)}'),
                  Text('Remaining: ${_formatBdt(remainingTarget)}'),
                  Text('Progress: ${progress.toStringAsFixed(2)}%'),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            );
          }

          final spent = _toDouble(values['spent']) * rate;
          final remaining = _toDouble(values['remaining']) * rate;
          final usage = _toDouble(values['usagePercent']);

          return AlertDialog(
            title: Text('${item.name} Summary'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Spent: ${_formatBdt(spent)}'),
                Text('Remaining: ${_formatBdt(remaining)}'),
                Text('Usage: ${usage.toStringAsFixed(2)}%'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }
}

class _BudgetsListView extends StatelessWidget {
  const _BudgetsListView({
    required this.mode,
    required this.budgets,
    required this.rate,
    required this.onCreate,
    required this.onEdit,
    required this.onDelete,
    required this.onViewSummary,
  });

  final BudgetMode mode;
  final List<BudgetItem> budgets;
  final double rate;
  final VoidCallback onCreate;
  final Future<void> Function(BudgetItem item) onEdit;
  final Future<void> Function(BudgetItem item) onDelete;
  final Future<void> Function(BudgetItem item) onViewSummary;

  @override
  Widget build(BuildContext context) {
    if (budgets.isEmpty) {
      return _EmptyState(
        message: mode == BudgetMode.saving
            ? 'No saving goals found.'
            : 'No expense budgets found.',
        onCreate: onCreate,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: budgets.length,
      itemBuilder: (context, index) {
        final item = budgets[index];
        final amountBdt = item.amountUsd * rate;

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text(item.name),
            subtitle: Text(
              '${_formatDate(item.periodStart)} - ${_formatDate(item.periodEnd)}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatBdt(amountBdt),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: item.type == BudgetMode.saving
                        ? const Color(0xFF00A36C)
                        : const Color(0xFFE23C3C),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'summary') {
                      onViewSummary(item);
                    }
                    if (value == 'edit') {
                      onEdit(item);
                    }
                    if (value == 'delete') {
                      onDelete(item);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'summary', child: Text('Summary')),
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BudgetFormDialog extends StatefulWidget {
  const _BudgetFormDialog({
    required this.defaultMode,
    required this.rate,
    required this.categories,
    this.initial,
  });

  final BudgetMode defaultMode;
  final double rate;
  final List<BudgetCategoryOption> categories;
  final BudgetItem? initial;

  @override
  State<_BudgetFormDialog> createState() => _BudgetFormDialogState();
}

class _BudgetFormDialogState extends State<_BudgetFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late DateTime _periodStart;
  late DateTime _periodEnd;
  late BudgetMode _mode;
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _mode = initial?.type ?? widget.defaultMode;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _amountController = TextEditingController(
      text: initial == null
          ? ''
          : (initial.amountUsd * widget.rate).toStringAsFixed(2),
    );
    _periodStart = initial?.periodStart ?? DateTime.now();
    _periodEnd = initial?.periodEnd ?? DateTime.now();
    _categoryId = initial?.categoryId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add Budget' : 'Edit Budget'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<BudgetMode>(
                multiSelectionEnabled: false,
                selected: <BudgetMode>{_mode},
                onSelectionChanged: (selection) {
                  setState(() {
                    _mode = selection.first;
                    if (_mode == BudgetMode.saving) {
                      _categoryId = null;
                    }
                  });
                },
                segments: const [
                  ButtonSegment<BudgetMode>(
                    value: BudgetMode.expense,
                    label: Text('Expense'),
                  ),
                  ButtonSegment<BudgetMode>(
                    value: BudgetMode.saving,
                    label: Text('Saving'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.length < 2) {
                    return 'Name must be at least 2 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Amount (BDT)'),
                validator: (value) {
                  final amount = double.tryParse((value ?? '').trim());
                  if (amount == null || amount <= 0) {
                    return 'Enter a valid amount.';
                  }
                  return null;
                },
              ),
              if (_mode == BudgetMode.expense) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _categoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Category (optional)',
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('All expense categories'),
                    ),
                    ...widget.categories.map(
                      (category) => DropdownMenuItem<String>(
                        value: category.id,
                        child: Text(category.name),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _categoryId = value;
                    });
                  },
                ),
              ],
              const SizedBox(height: 12),
              InkWell(
                onTap: () => _pickDate(isStart: true),
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Period Start'),
                  child: Row(
                    children: [
                      Text(_formatDate(_periodStart)),
                      const Spacer(),
                      const Icon(Icons.calendar_month_rounded, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => _pickDate(isStart: false),
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Period End'),
                  child: Row(
                    children: [
                      Text(_formatDate(_periodEnd)),
                      const Spacer(),
                      const Icon(Icons.calendar_month_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            if (_periodStart.isAfter(_periodEnd)) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Period start must be before period end.'),
                ),
              );
              return;
            }

            Navigator.of(context).pop(
              _BudgetFormResult(
                mode: _mode,
                name: _nameController.text.trim(),
                amountBdt: double.parse(_amountController.text.trim()),
                categoryId: _mode == BudgetMode.saving ? null : _categoryId,
                periodStart: _periodStart,
                periodEnd: DateTime(
                  _periodEnd.year,
                  _periodEnd.month,
                  _periodEnd.day,
                  23,
                  59,
                  59,
                  999,
                ),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _periodStart : _periodEnd;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selected == null) {
      return;
    }

    setState(() {
      if (isStart) {
        _periodStart = selected;
      } else {
        _periodEnd = selected;
      }
    });
  }
}

class _BudgetFormResult {
  const _BudgetFormResult({
    required this.mode,
    required this.name,
    required this.amountBdt,
    required this.periodStart,
    required this.periodEnd,
    this.categoryId,
  });

  final BudgetMode mode;
  final String name;
  final double amountBdt;
  final String? categoryId;
  final DateTime periodStart;
  final DateTime periodEnd;
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message, required this.onCreate});

  final String message;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.account_balance_wallet_outlined, size: 40),
            const SizedBox(height: 12),
            Text(
              message,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureErrorState extends StatelessWidget {
  const _FeatureErrorState({required this.message, required this.onRetry});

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
            const Icon(Icons.error_outline_rounded, size: 38),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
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

double _toDouble(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String _formatBdt(double value) => 'BDT ${value.toStringAsFixed(2)}';

String _formatDate(DateTime date) {
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  return '$d/$m/${date.year}';
}
