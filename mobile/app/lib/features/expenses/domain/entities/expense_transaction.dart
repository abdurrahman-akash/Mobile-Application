class ExpenseCategoryOption {
  const ExpenseCategoryOption({
    required this.id,
    required this.name,
    required this.type,
  });

  final String id;
  final String name;
  final String type;

  factory ExpenseCategoryOption.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryOption(
      id: _readString(json['_id']).isEmpty
          ? _readString(json['id'])
          : _readString(json['_id']),
      name: _readString(json['name']),
      type: _readString(json['type']),
    );
  }
}

class ExpenseTransaction {
  const ExpenseTransaction({
    required this.id,
    required this.amountUsd,
    required this.occurredAt,
    required this.categoryId,
    required this.categoryName,
    this.note,
  });

  final String id;
  final double amountUsd;
  final DateTime occurredAt;
  final String categoryId;
  final String categoryName;
  final String? note;

  factory ExpenseTransaction.fromJson(Map<String, dynamic> json) {
    final categoryRaw = json['categoryId'];
    final categoryMap = _toMap(categoryRaw);

    final categoryId = _readString(categoryMap['_id']).isNotEmpty
        ? _readString(categoryMap['_id'])
        : _readString(categoryRaw);

    final categoryName = _readString(categoryMap['name']);

    return ExpenseTransaction(
      id: _readString(json['_id']).isEmpty
          ? _readString(json['id'])
          : _readString(json['_id']),
      amountUsd: _toDouble(json['amount']),
      occurredAt: DateTime.tryParse(_readString(json['occurredAt'])) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      categoryId: categoryId,
      categoryName: categoryName,
      note: _readNullableString(json['note']),
    );
  }
}

Map<String, dynamic> _toMap(dynamic value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return <String, dynamic>{};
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
  if (normalized.isEmpty) {
    return null;
  }
  return normalized;
}
