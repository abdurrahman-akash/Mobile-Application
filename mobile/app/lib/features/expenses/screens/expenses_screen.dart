import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/expense_transaction.dart';
import '../providers/expenses_providers.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _isMutating = false;

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(expenseTransactionsProvider(_month));
    final rateAsync = ref.watch(expensesRateProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (_isMutating) const LinearProgressIndicator(minHeight: 2),
            _ExpenseMonthHeader(
              month: _month,
              onPrevious: () => setState(() {
                _month = DateTime(_month.year, _month.month - 1, 1);
              }),
              onNext: () => setState(() {
                _month = DateTime(_month.year, _month.month + 1, 1);
              }),
            ),
            Expanded(
              child: rateAsync.when(
                data: (rate) => txAsync.when(
                  data: (items) => _ExpensesListView(
                    items: items,
                    rate: rate,
                    onCreate: () => _openForm(),
                    onEdit: _openForm,
                    onDelete: _deleteExpense,
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) => _FeatureErrorState(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(expenseTransactionsProvider(_month)),
                  ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _FeatureErrorState(
                  message: error.toString(),
                  onRetry: () => ref.invalidate(expensesRateProvider),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'expenses_fab',
        onPressed: _isMutating ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Expense'),
      ),
    );
  }

  Future<void> _openForm([ExpenseTransaction? editing]) async {
    try {
      final categories = await ref.read(expenseCategoriesProvider.future);
      final rate = await ref.read(expensesRateProvider.future);

      if (!mounted) {
        return;
      }

      final result = await showDialog<_ExpenseFormResult>(
        context: context,
        builder: (context) {
          return _ExpenseFormDialog(
            categories: categories,
            rate: rate,
            initial: editing,
          );
        },
      );

      if (result == null) {
        return;
      }

      setState(() {
        _isMutating = true;
      });

      final amountUsd = result.amountBdt / rate;
      final dataSource = ref.read(expensesDataSourceProvider);

      if (editing == null) {
        await dataSource.createExpense(
          amountUsd: amountUsd,
          categoryId: result.categoryId,
          occurredAt: result.occurredAt,
          note: result.note,
        );
      } else {
        await dataSource.updateExpense(
          id: editing.id,
          amountUsd: amountUsd,
          categoryId: result.categoryId,
          occurredAt: result.occurredAt,
          note: result.note,
        );
      }

      ref.invalidate(expenseTransactionsProvider(_month));

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(editing == null ? 'Expense added.' : 'Expense updated.'),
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

  Future<void> _deleteExpense(ExpenseTransaction item) async {
    final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete expense'),
            content: Text('Delete "${item.categoryName}" expense entry?'),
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

      await ref.read(expensesDataSourceProvider).deleteExpense(item.id);
      ref.invalidate(expenseTransactionsProvider(_month));

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expense deleted.')),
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
}

class _ExpenseMonthHeader extends StatelessWidget {
  const _ExpenseMonthHeader({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          Text(
            'Expenses',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const Spacer(),
          IconButton(
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text(_monthLabel(month)),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _ExpensesListView extends StatelessWidget {
  const _ExpensesListView({
    required this.items,
    required this.rate,
    required this.onCreate,
    required this.onEdit,
    required this.onDelete,
  });

  final List<ExpenseTransaction> items;
  final double rate;
  final VoidCallback onCreate;
  final Future<void> Function(ExpenseTransaction) onEdit;
  final Future<void> Function(ExpenseTransaction) onDelete;

  @override
  Widget build(BuildContext context) {
    final totalBdt = items.fold<double>(
      0,
      (sum, item) => sum + (item.amountUsd * rate),
    );

    if (items.isEmpty) {
      return _EmptyState(onCreate: onCreate);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: items.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: const Text('Monthly Expense Total'),
              subtitle: Text(_formatDateMonth(items.first.occurredAt)),
              trailing: Text(
                _formatBdt(totalBdt),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFE23C3C),
                ),
              ),
            ),
          );
        }

        final item = items[index - 1];
        final amountBdt = item.amountUsd * rate;

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.north_rounded),
            ),
            title: Text(item.categoryName),
            subtitle: Text(
              '${_formatDate(item.occurredAt)}${item.note == null ? '' : ' · ${item.note}'}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatBdt(amountBdt),
                  style: const TextStyle(
                    color: Color(0xFFE23C3C),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit(item);
                    }
                    if (value == 'delete') {
                      onDelete(item);
                    }
                  },
                  itemBuilder: (context) => const [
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

class _ExpenseFormDialog extends StatefulWidget {
  const _ExpenseFormDialog({
    required this.categories,
    required this.rate,
    this.initial,
  });

  final List<ExpenseCategoryOption> categories;
  final double rate;
  final ExpenseTransaction? initial;

  @override
  State<_ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<_ExpenseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late DateTime _occurredAt;
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _amountController = TextEditingController(
      text: initial == null
          ? ''
          : (initial.amountUsd * widget.rate).toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: initial?.note ?? '');
    _occurredAt = initial?.occurredAt ?? DateTime.now();
    _categoryId = initial?.categoryId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add Expense' : 'Edit Expense'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount (BDT)',
                ),
                validator: (value) {
                  final number = double.tryParse((value ?? '').trim());
                  if (number == null || number <= 0) {
                    return 'Enter a valid amount.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: widget.categories
                    .map(
                      (category) => DropdownMenuItem<String>(
                        value: category.id,
                        child: Text(category.name),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) {
                  setState(() {
                    _categoryId = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Category is required.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Date'),
                  child: Row(
                    children: [
                      Text(_formatDate(_occurredAt)),
                      const Spacer(),
                      const Icon(Icons.calendar_month_rounded, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                ),
                maxLines: 2,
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
            Navigator.of(context).pop(
              _ExpenseFormResult(
                amountBdt: double.parse(_amountController.text.trim()),
                categoryId: _categoryId!,
                occurredAt: _occurredAt,
                note: _noteController.text.trim(),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selected == null) {
      return;
    }

    setState(() {
      _occurredAt = DateTime(
        selected.year,
        selected.month,
        selected.day,
        _occurredAt.hour,
        _occurredAt.minute,
      );
    });
  }
}

class _ExpenseFormResult {
  const _ExpenseFormResult({
    required this.amountBdt,
    required this.categoryId,
    required this.occurredAt,
    this.note,
  });

  final double amountBdt;
  final String categoryId;
  final DateTime occurredAt;
  final String? note;
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.money_off_csred_outlined, size: 40),
            const SizedBox(height: 12),
            Text(
              'No expenses found for this month.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Expense'),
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

String _formatBdt(double value) => 'BDT ${value.toStringAsFixed(2)}';

String _formatDate(DateTime date) {
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  return '$d/$m/${date.year}';
}

String _monthLabel(DateTime month) {
  return '${month.month.toString().padLeft(2, '0')}/${month.year}';
}

String _formatDateMonth(DateTime date) {
  return '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
