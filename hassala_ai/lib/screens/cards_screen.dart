import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/card.dart';
import '../services/api_service.dart';

/// شاشة «بطاقاتي» — إضافة وعرض وحذف بطاقات البنوك والمحافظ.
/// المعاملات اللي بتتكتشف من رسايل الـ SMS بتتربط بالبطاقة أوتوماتيك
/// من السيرفر (مطابقة اسم البنك)، واسم البطاقة بيظهر في «آخر المعاملات».
class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key, required this.api});
  final ApiService api;
  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  List<UserCard> _cards = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _cards = await widget.api.fetchCards();
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(UserCard card) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(card.displayName),
        content: Text(context.tr('delete')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.tr('delete'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.api.deleteCard(card.id);
      _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  void _showAddForm() {
    String bank = kBanks.first;
    String type = 'debit';
    final last4Ctrl = TextEditingController();
    final nickCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(context.tr('cards_add')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                initialValue: bank,
                decoration: InputDecoration(labelText: context.tr('cards_bank')),
                items: kBanks
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (v) => setDlg(() => bank = v ?? kBanks.first),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: InputDecoration(labelText: context.tr('cards_type')),
                items: kCardTypeLabels.keys
                    .map((t) => DropdownMenuItem(
                        value: t, child: Text(context.tr(kCardTypeLabels[t]!))))
                    .toList(),
                onChanged: (v) => setDlg(() => type = v ?? 'debit'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: last4Ctrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(
                    labelText: context.tr('cards_last4'), counterText: ''),
              ),
              TextField(
                controller: nickCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('cards_nickname')),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('cancel'))),
            FilledButton(
              onPressed: () async {
                try {
                  await widget.api.addCard(
                    bank: bank,
                    cardType: type,
                    last4: last4Ctrl.text.trim(),
                    nickname: nickCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                } on ApiException catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(e.message)));
                  }
                }
              },
              child: Text(context.tr('save')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('cards_title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddForm,
        icon: const Icon(Icons.add_card),
        label: Text(context.tr('cards_add')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                        onPressed: _load, child: Text(context.tr('retry'))),
                  ]),
                )
              : _cards.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                          child: Text(context.tr('cards_empty'),
                              textAlign: TextAlign.center)),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _cards.length,
                        itemBuilder: (_, i) {
                          final c = _cards[i];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Icon(c.cardType == 'wallet'
                                    ? Icons.account_balance_wallet_outlined
                                    : Icons.credit_card),
                              ),
                              title: Text(c.displayName),
                              subtitle: Text(
                                  '${c.bank} • ${context.tr(kCardTypeLabels[c.cardType] ?? 'cards_type_debit')}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip: context.tr('delete'),
                                onPressed: () => _delete(c),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
