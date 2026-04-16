class DashboardSummary {
  const DashboardSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.netSaving,
    required this.transactionCount,
    required this.savingGoalTarget,
    required this.savingGoalProgress,
    required this.activeSavingGoals,
  });

  final double totalIncome;
  final double totalExpense;
  final double netSaving;
  final int transactionCount;
  final double savingGoalTarget;
  final double savingGoalProgress;
  final int activeSavingGoals;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final totals = _toMap(json['totals']);
    final savingGoals = _toMap(json['savingGoals']);

    return DashboardSummary(
      totalIncome: _toDouble(totals['totalIncome']),
      totalExpense: _toDouble(totals['totalExpense']),
      netSaving: _toDouble(totals['netSaving']),
      transactionCount: _toInt(totals['transactionCount']),
      savingGoalTarget: _toDouble(savingGoals['targetTotal']),
      savingGoalProgress: _toDouble(savingGoals['progressPercent']),
      activeSavingGoals: _toInt(savingGoals['activeGoals']),
    );
  }
}

class MonthlyPoint {
  const MonthlyPoint({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.netSaving,
  });

  final int year;
  final int month;
  final double income;
  final double expense;
  final double netSaving;

  factory MonthlyPoint.fromJson(Map<String, dynamic> json) {
    return MonthlyPoint(
      year: _toInt(json['year']),
      month: _toInt(json['month']),
      income: _toDouble(json['income']),
      expense: _toDouble(json['expense']),
      netSaving: _toDouble(json['netSaving']),
    );
  }
}

class CurrencyRate {
  const CurrencyRate({
    required this.rate,
    required this.source,
    required this.isStale,
  });

  final double rate;
  final String source;
  final bool isStale;

  factory CurrencyRate.fromJson(Map<String, dynamic> json) {
    return CurrencyRate(
      rate: _toDouble(json['rate']),
      source: _toString(json['source']),
      isStale: json['isStale'] == true,
    );
  }
}

class DashboardOverview {
  const DashboardOverview({
    required this.summary,
    required this.monthly,
    required this.currencyRate,
  });

  final DashboardSummary summary;
  final List<MonthlyPoint> monthly;
  final CurrencyRate currencyRate;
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

int _toInt(dynamic value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String _toString(dynamic value) {
  return value?.toString() ?? '';
}
