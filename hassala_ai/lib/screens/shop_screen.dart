import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../models/shop_offer.dart';
import '../services/api_service.dart';

/// شاشة «اشتري» — مساعد التسوّق: اكتب الحاجة اللي عايزها والمدينة
/// والميزانية، والسيرفر بيدوّر على عروض حقيقية بـ Gemini + Google Search.
/// الأسعار تقريبية دايمًا — واللينك بيظهر بس لو جاي من نتيجة بحث حقيقية.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.api, this.initialQuery = ''});
  final ApiService api;
  final String initialQuery;
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final _queryCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'القاهرة');
  final _budgetCtrl = TextEditingController();
  ShopSearchResult? _result;
  bool _busy = false;
  String? _error;
  bool _searched = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.isNotEmpty) {
      _queryCtrl.text = widget.initialQuery;
      // جاي من هدف تحويش مكتمل — ابحث أوتوماتيك
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    _cityCtrl.dispose();
    _budgetCtrl.dispose();
    super.dispose();
  }

  String _fmt(double v) =>
      '${NumberFormat.decimalPattern('ar_EG').format(v)} ج.م';

  Future<void> _search() async {
    final q = _queryCtrl.text.trim();
    if (q.length < 2) return;
    setState(() {
      _busy = true;
      _error = null;
      _searched = true;
    });
    try {
      _result = await widget.api.shopSearch(
        query: q,
        city: _cityCtrl.text.trim().isEmpty ? 'القاهرة' : _cityCtrl.text.trim(),
        maxBudget: double.tryParse(_budgetCtrl.text.trim()),
      );
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('shop_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _queryCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: context.tr('shop_what'),
              hintText: context.tr('shop_hint'),
              prefixIcon: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _cityCtrl,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: context.tr('shop_city'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _budgetCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: context.tr('shop_budget'),
                  suffixText: 'ج.م',
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _search,
              icon: _busy
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.search),
              label: Text(context.tr('search')),
            ),
          ),
          const SizedBox(height: 16),
          if (_busy)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SelectableText(_error!),
              ),
            )
          else if (!_searched)
            Text(context.tr('shop_empty'), textAlign: TextAlign.center)
          else if (_result == null || _result!.offers.isEmpty)
            Text(context.tr('shop_no_results'), textAlign: TextAlign.center)
          else ...[
            if (_result!.summary.isNotEmpty)
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(_result!.summary),
                ),
              ),
            const SizedBox(height: 8),
            ..._result!.offers.map((o) => _offerCard(o)),
            const SizedBox(height: 8),
            Text(
              _result!.disclaimer,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _offerCard(ShopOffer o) {
    final isCheapest = _result!.cheapest == o;
    return Card(
      color: isCheapest
          ? Theme.of(context).colorScheme.secondaryContainer
          : null,
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(isCheapest ? Icons.star : Icons.storefront_outlined),
        ),
        title: Text(
            '${o.productName}${isCheapest ? '  •  ${context.tr('shop_cheapest')}' : ''}'),
        subtitle: Text(
            '${o.store}${o.area.isNotEmpty ? ' — ${o.area}' : ''}'
            '${o.notes.isNotEmpty ? '\n${o.notes}' : ''}'),
        isThreeLine: o.notes.isNotEmpty,
        trailing: Text(_fmt(o.priceEgp),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        onTap: o.hasUrl
            ? () async {
                final uri = Uri.parse(o.urlOrPlace);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              }
            : null,
      ),
    );
  }
}
