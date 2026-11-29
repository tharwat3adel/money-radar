import 'transaction.dart';

class DashboardData {
  final double spent;
  final double income;
  final double? budgetLimit;
  final double? remaining;
  final Map<String, double> byCategory;
  final double burnRatePerDay;
  final double? allowedPerDay;
  final bool overBurnRate;
  final List<AppTransaction> recent;
  final int daysPassed;
  final int daysInMonth;

  const DashboardData({
    required this.spent, required this.income, this.budgetLimit,
    this.remaining, required this.byCategory, required this.burnRatePerDay,
    this.allowedPerDay, required this.overBurnRate, required this.recent,
    required this.daysPassed, required this.daysInMonth,
  });

  /// نسبة استهلاك الميزانية (0..1) — لشريط التقدّم، و null لو مفيش ميزانية.
  double? get budgetUsedRatio => (budgetLimit == null || budgetLimit == 0)
      ? null
      : (spent / budgetLimit!).clamp(0.0, 1.0);

  factory DashboardData.fromJson(Map<String, dynamic> j) {
    final rawCats = (j['by_category'] as Map?) ?? {};
    return DashboardData(
      spent: (j['spent'] as num?)?.toDouble() ?? 0,
      income: (j['income'] as num?)?.toDouble() ?? 0,
      budgetLimit: (j['budget_limit'] as num?)?.toDouble(),
      remaining: (j['remaining'] as num?)?.toDouble(),
      byCategory: rawCats.map(
          (k, v) => MapEntry(k.toString(), (v as num).toDouble())),
      burnRatePerDay: (j['burn_rate_per_day'] as num?)?.toDouble() ?? 0,
      allowedPerDay: (j['allowed_per_day'] as num?)?.toDouble(),
      overBurnRate: j['over_burn_rate'] == true,
      recent: ((j['recent'] as List?) ?? [])
          .map((e) => AppTransaction.fromJson(
              Map<String, dynamic>.from(e as Map)))
          .toList(),
      daysPassed: (j['days_passed'] as num?)?.toInt() ?? 1,
      daysInMonth: (j['days_in_month'] as num?)?.toInt() ?? 30,
    );
  }
}
