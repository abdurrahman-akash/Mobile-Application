import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/category_item.dart';
import '../providers/categories_providers.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  bool _isMutating = false;

  @override
  Widget build(BuildContext context) {
    final type = ref.watch(categoriesTypeFilterProvider);
    final categoriesAsync = ref.watch(categoriesListProvider);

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
                    'Categories',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<String>(
                selected: <String>{type},
                onSelectionChanged: (selection) {
                  ref.read(categoriesTypeFilterProvider.notifier).state =
                      selection.first;
                },
                segments: const [
                  ButtonSegment<String>(
                    value: 'expense',
                    label: Text('Expense'),
                    icon: Icon(Icons.money_off_rounded),
                  ),
                  ButtonSegment<String>(
                    value: 'income',
                    label: Text('Income'),
                    icon: Icon(Icons.south_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: categoriesAsync.when(
                data: (items) {
                  if (items.isEmpty) {
                    return _EmptyState(
                      onCreate: () => _openCategoryForm(type: type),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _parseColor(item.color)
                                .withValues(alpha: 0.15),
                            child: Icon(
                              item.type == 'income'
                                  ? Icons.south_rounded
                                  : Icons.north_rounded,
                              color: _parseColor(item.color),
                            ),
                          ),
                          title: Text(item.name),
                          subtitle: Text(item.type.toUpperCase()),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                _openCategoryForm(type: item.type, editing: item);
                              }
                              if (value == 'delete') {
                                _deleteCategory(item);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(value: 'delete', child: Text('Delete')),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _ErrorState(
                  message: error.toString(),
                  onRetry: () => ref.invalidate(categoriesListProvider),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'categories_fab',
        onPressed: _isMutating ? null : () => _openCategoryForm(type: type),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Category'),
      ),
    );
  }

  Future<void> _openCategoryForm({
    required String type,
    CategoryItem? editing,
  }) async {
    final result = await showDialog<_CategoryFormResult>(
      context: context,
      builder: (context) => _CategoryFormDialog(
        initialType: type,
        initial: editing,
      ),
    );

    if (result == null) {
      return;
    }

    try {
      setState(() {
        _isMutating = true;
      });

      final source = ref.read(categoriesDataSourceProvider);

      if (editing == null) {
        await source.createCategory(
          name: result.name,
          type: result.type,
          icon: result.icon,
          color: result.color,
        );
      } else {
        await source.updateCategory(
          id: editing.id,
          name: result.name,
          type: result.type,
          icon: result.icon,
          color: result.color,
        );
      }

      ref.invalidate(categoriesListProvider);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(editing == null ? 'Category created.' : 'Category updated.'),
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

  Future<void> _deleteCategory(CategoryItem item) async {
    final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete category'),
            content: Text('Delete "${item.name}" category?'),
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

      await ref.read(categoriesDataSourceProvider).deleteCategory(item.id);
      ref.invalidate(categoriesListProvider);

      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Category deleted.')),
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

class _CategoryFormDialog extends StatefulWidget {
  const _CategoryFormDialog({
    required this.initialType,
    this.initial,
  });

  final String initialType;
  final CategoryItem? initial;

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _iconController;
  late final TextEditingController _colorController;
  late String _type;

  @override
  void initState() {
    super.initState();
    _type = widget.initial?.type ?? widget.initialType;
    _nameController = TextEditingController(text: widget.initial?.name ?? '');
    _iconController = TextEditingController(text: widget.initial?.icon ?? '');
    _colorController = TextEditingController(text: widget.initial?.color ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _iconController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add Category' : 'Edit Category'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<String>(
                selected: <String>{_type},
                onSelectionChanged: (selection) {
                  setState(() {
                    _type = selection.first;
                  });
                },
                segments: const [
                  ButtonSegment<String>(value: 'expense', label: Text('Expense')),
                  ButtonSegment<String>(value: 'income', label: Text('Income')),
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
                controller: _iconController,
                decoration: const InputDecoration(
                  labelText: 'Icon (optional)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _colorController,
                decoration: const InputDecoration(
                  labelText: 'Color hex (optional)',
                  hintText: '#1d4ed8',
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) {
                    return null;
                  }
                  final regex = RegExp(r'^#([A-Fa-f0-9]{6}|[A-Fa-f0-9]{3})$');
                  if (!regex.hasMatch(text)) {
                    return 'Enter valid hex color.';
                  }
                  return null;
                },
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
              _CategoryFormResult(
                type: _type,
                name: _nameController.text.trim(),
                icon: _iconController.text.trim(),
                color: _colorController.text.trim(),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _CategoryFormResult {
  const _CategoryFormResult({
    required this.type,
    required this.name,
    this.icon,
    this.color,
  });

  final String type;
  final String name;
  final String? icon;
  final String? color;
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
            const Icon(Icons.category_outlined, size: 40),
            const SizedBox(height: 12),
            Text(
              'No categories found.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Category'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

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
            Text(message, textAlign: TextAlign.center),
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

Color _parseColor(String? hex) {
  final raw = (hex ?? '').trim();
  if (raw.isEmpty) {
    return const Color(0xFF6F4AE7);
  }

  final hexClean = raw.startsWith('#') ? raw.substring(1) : raw;
  if (hexClean.length == 6) {
    return Color(int.parse('FF$hexClean', radix: 16));
  }
  if (hexClean.length == 3) {
    final expanded =
        '${hexClean[0]}${hexClean[0]}${hexClean[1]}${hexClean[1]}${hexClean[2]}${hexClean[2]}';
    return Color(int.parse('FF$expanded', radix: 16));
  }

  return const Color(0xFF6F4AE7);
}
