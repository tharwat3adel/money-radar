class AppTransaction {
  final String? id;
  final String type; // expense | income
  final double amount;
  final String category;
  final String? merchant;
  final String? sourceRef;
  final String? cardNickname; // اسم البطاقة اللي اتخصمت منها (لو اتربطت)
  final DateTime? occurredAt;

  const AppTransaction({
    this.id, required this.type, required this.amount,
    required this.category, this.merchant, this.sourceRef, this.cardNickname, this.occurredAt,
  });

  bool get isExpense => type == 'expense';

  factory AppTransaction.fromJson(Map<String, dynamic> j) => AppTransaction(
        id: j['id']?.toString(),
        type: (j['type'] ?? 'expense').toString(),
        amount: (j['amount'] as num?)?.toDouble() ?? 0,
        category: (j['category'] ?? 'other').toString(),
        merchant: j['merchant']?.toString(),
        sourceRef: j['source_ref']?.toString(),
        cardNickname: j['card_nickname']?.toString(),
        occurredAt: j['occurred_at'] != null
            ? DateTime.tryParse(j['occurred_at'].toString())
            : null,
      );
}

/// أسماء الفئات بالعربي — نفس مفاتيح SQL و FastAPI بالحرف.
const Map<String, String> kCategoryAr = {
  'food': 'أكل وشرب', 'transport': 'مواصلات', 'bills': 'فواتير وخدمات',
  'shopping': 'تسوّق', 'health': 'صحة', 'entertainment': 'ترفيه',
  'transfer': 'تحويلات', 'income': 'دخل', 'education': 'تعليم',
  'other': 'أخرى',
};

String categoryAr(String key) => kCategoryAr[key] ?? 'أخرى';
