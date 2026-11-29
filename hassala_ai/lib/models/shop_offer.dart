/// عرض سعر من مساعد التسوّق (POST /shop-search).
/// الـ URL بييجي بس من نتايج بحث جوجل الحقيقية — غير كده بيبقى اسم المتجر والمنطقة.
class ShopOffer {
  final String store;
  final String productName;
  final double priceEgp;
  final String urlOrPlace;
  final String area;
  final String notes;

  const ShopOffer({
    required this.store,
    required this.productName,
    required this.priceEgp,
    required this.urlOrPlace,
    this.area = '',
    this.notes = '',
  });

  bool get hasUrl =>
      urlOrPlace.startsWith('http://') || urlOrPlace.startsWith('https://');

  factory ShopOffer.fromJson(Map<String, dynamic> j) => ShopOffer(
        store: (j['store'] ?? '').toString(),
        productName: (j['product_name'] ?? '').toString(),
        priceEgp: (j['price_egp'] as num?)?.toDouble() ?? 0,
        urlOrPlace: (j['url_or_place'] ?? '').toString(),
        area: (j['area'] ?? '').toString(),
        notes: (j['notes'] ?? '').toString(),
      );
}

class ShopSearchResult {
  final List<ShopOffer> offers;
  final ShopOffer? cheapest;
  final String summary;
  final String disclaimer;
  final bool grounded;

  const ShopSearchResult({
    required this.offers,
    this.cheapest,
    required this.summary,
    required this.disclaimer,
    required this.grounded,
  });

  factory ShopSearchResult.fromJson(Map<String, dynamic> j) {
    final offers = ((j['offers'] as List?) ?? [])
        .map((e) => ShopOffer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    offers.sort((a, b) => a.priceEgp.compareTo(b.priceEgp));
    return ShopSearchResult(
      offers: offers,
      cheapest: offers.isNotEmpty ? offers.first : null,
      summary: (j['best_deal_summary'] ?? '').toString(),
      disclaimer: (j['disclaimer'] ?? '').toString(),
      grounded: j['grounded'] == true,
    );
  }
}
