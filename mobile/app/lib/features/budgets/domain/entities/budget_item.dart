enum BudgetMode { expense, saving }

class BudgetCategoryOption {
  const BudgetCategoryOption({
    required this.id,
    required this.name,
    required this.type,
  });

  final String id;
  final String name;
  final String type;

  factory BudgetCategoryOption.fromJson(Map<String, dynamic> json) {
    return BudgetCategoryOption(
      id: _readString(json['_id']).isEmpty
          ? _readString(json['id'])
          : _readString(json['_id']),
      name: _readString(json['name']),
      type: _readString(json['type']),
    );
  }
}

class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.name,
    required this.type,
    required this.amountUsd,
    required this.periodStart,
    required this.periodEnd,
    this.categoryId,
  });

  final String id;
  final String name;
  final BudgetMode type;
  final double amountUsd;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String? categoryId;

  factory BudgetItem.fromJson(Map<String, dynamic> json) {
    final rawType = _readString(json['type']).toLowerCase();

    return BudgetItem(
      id: _readString(json['_id']).isEmpty
          ? _readString(json['id'])
          : _readString(json['_id']),
      name: _readString(json['name']),
      type: rawType == 'saving' ? BudgetMode.saving : BudgetMode.expense,
      amountUsd: _toDouble(json['amount']),
      periodStart: DateTime.tryParse(_readString(json['periodStart'])) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      periodEnd: DateTime.tryParse(_readString(json['periodEnd'])) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      categoryId: _readNullableString(json['categoryId']),
    );
  }
}

class BudgetSummary {
  const BudgetSummary({
    required this.mode,
    required this.values,
  });

  final BudgetMode mode;
  final Map<String, dynamic> values;

  factory BudgetSummary.fromJson(Map<String, dynamic> json) {
    final modeRaw = _readString(json['mode']).toLowerCase();
    return BudgetSummary(
      mode: modeRaw == 'saving' ? BudgetMode.saving : BudgetMode.expense,
      values: Map<String, dynamic>.from(json),
    );
  }
}

double _toDouble(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String _readString(dynamic value) {
  return value?.toString() ?? '';
}

String? _readNullableString(dynamic value) {
  final normalized = value?.toString().trim() ?? '';
  if (normalized.isEmpty || normalized == 'null') {
    return null;
  }
  return normalized;
}
