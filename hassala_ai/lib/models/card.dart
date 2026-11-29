/// بطاقة بنك أو محفظة إلكترونية (جدول cards في Supabase).
class UserCard {
  final String id;
  final String bank; // الأهلي، مصر، CIB، QNB، فودافون كاش…
  final String cardType; // debit | credit | meezah | wallet
  final String? last4;
  final String? nickname;

  const UserCard({
    required this.id,
    required this.bank,
    required this.cardType,
    this.last4,
    this.nickname,
  });

  String get displayName {
    if (nickname != null && nickname!.isNotEmpty) return nickname!;
    if (last4 != null && last4!.isNotEmpty) return '$bank ••$last4';
    return bank;
  }

  factory UserCard.fromJson(Map<String, dynamic> j) => UserCard(
        id: (j['id'] ?? '').toString(),
        bank: (j['bank'] ?? '').toString(),
        cardType: (j['card_type'] ?? 'debit').toString(),
        last4: j['last4']?.toString(),
        nickname: j['nickname']?.toString(),
      );
}

/// البنوك والمحافظ المتاحة في فورم إضافة بطاقة.
const List<String> kBanks = [
  'الأهلي',
  'مصر',
  'CIB',
  'QNB',
  'فودافون كاش',
  'اتصالات كاش',
  'أورنج كاش',
  'ميزة',
];

/// أنواع البطاقات — المفتاح هو اللي بيتخزن في قاعدة البيانات.
const Map<String, String> kCardTypeLabels = {
  'debit': 'cards_type_debit',
  'credit': 'cards_type_credit',
  'meezah': 'cards_type_meezah',
  'wallet': 'cards_type_wallet',
};
