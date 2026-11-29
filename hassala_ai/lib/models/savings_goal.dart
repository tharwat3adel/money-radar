/// هدف تحويش (جدول savings_goals في Supabase).
class SavingsGoal {
  final String id;
  final String title;
  final double targetAmount;
  final double savedAmount;
  final DateTime? deadline;

  const SavingsGoal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.savedAmount,
    this.deadline,
  });

  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);
  double get remaining => (targetAmount - savedAmount).clamp(0, double.infinity);
  bool get isComplete => savedAmount >= targetAmount;

  /// المبلغ اللي لازم يتحوّش كل شهر عشان يوصل للهدف في ميعاده.
  /// null لو مفيش ميعاد — أو لو الهدف خلص أصلًا.
  double? get monthlyNeeded {
    if (isComplete || deadline == null) return null;
    final daysLeft = deadline!.difference(DateTime.now()).inDays;
    final monthsLeft = (daysLeft / 30).ceil().clamp(1, 1200);
    return remaining / monthsLeft;
  }

  factory SavingsGoal.fromJson(Map<String, dynamic> j) => SavingsGoal(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        targetAmount: (j['target_amount'] as num?)?.toDouble() ?? 0,
        savedAmount: (j['saved_amount'] as num?)?.toDouble() ?? 0,
        deadline: j['deadline'] != null
            ? DateTime.tryParse(j['deadline'].toString())
            : null,
      );
}
