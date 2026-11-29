import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../models/savings_goal.dart';
import '../widgets/animated_progress_bar.dart';
import '../services/api_service.dart';

/// شاشة «احوش» — أهداف التحويش: تقدّم كل هدف، والمبلغ الشهري المطلوب،
/// وزرار «زود مبلغ»، وحالة الاحتفال لما الهدف يكمل مع زرار يفتح «اشتري».
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key, required this.api, required this.onFindBestDeal});
  final ApiService api;
  final void Function(String query) onFindBestDeal;
  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  List<SavingsGoal> _goals = [];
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
      _goals = await widget.api.fetchGoals();
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmt(double v, String lang) =>
      '${NumberFormat.decimalPattern(lang == 'ar' ? 'ar_EG' : 'en').format(v)} ج.م';

  void _showAddGoal() {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    DateTime? deadline;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(context.tr('goals_add')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('goals_name'),
                    hintText: 'تلاجة جديدة'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: context.tr('goals_target'), suffixText: 'ج.م'),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Text(deadline == null
                      ? context.tr('no_deadline')
                      : DateFormat('d MMM yyyy').format(deadline!)),
                ),
                TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (picked != null) setDlg(() => deadline = picked);
                  },
                  child: Text(context.tr('goals_deadline')),
                ),
              ]),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('cancel'))),
            FilledButton(
              onPressed: () async {
                final target = double.tryParse(targetCtrl.text.trim()) ?? 0;
                if (titleCtrl.text.trim().isEmpty || target <= 0) return;
                try {
                  await widget.api.addGoal(
                    title: titleCtrl.text.trim(),
                    targetAmount: target,
                    deadline: deadline == null
                        ? null
                        : DateFormat('yyyy-MM-dd').format(deadline!),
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

  void _showAddMoney(SavingsGoal goal) {
    final amountCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(goal.title),
        content: TextField(
          controller: amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
              labelText: context.tr('amount'), suffixText: 'ج.م'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel'))),
          FilledButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
              if (amount <= 0) return;
              try {
                await widget.api.addToGoal(goal.id, amount);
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
    );
  }

  Future<void> _delete(SavingsGoal goal) async {
    try {
      await widget.api.deleteGoal(goal.id);
      _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('goals_title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddGoal,
        icon: const Icon(Icons.savings_outlined),
        label: Text(context.tr('goals_add')),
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
              : _goals.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                          child: Text(context.tr('goals_empty'),
                              textAlign: TextAlign.center)),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _goals.length,
                        itemBuilder: (_, i) => _goalCard(_goals[i], lang),
                      ),
                    ),
    );
  }

  Widget _goalCard(SavingsGoal g, String lang) {
    final monthly = g.monthlyNeeded;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(g.title,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: context.tr('delete'),
                onPressed: () => _delete(g),
              ),
            ]),
            const SizedBox(height: 8),
            AnimatedProgressBar(value: g.progress),
            const SizedBox(height: 8),
            Text(
                '${_fmt(g.savedAmount, lang)} / ${_fmt(g.targetAmount, lang)}'
                '  •  ${(g.progress * 100).round()}%'),
            Text(
                '${context.tr('goals_remaining')}: ${_fmt(g.remaining, lang)}'
                '${monthly != null ? '  •  ${context.tr('goals_monthly')}: ${_fmt(monthly, lang)}' : ''}'),
            if (g.deadline != null)
              Text(DateFormat('d MMM yyyy', lang == 'ar' ? 'ar_EG' : 'en')
                  .format(g.deadline!)),
            const SizedBox(height: 12),
            if (g.isComplete) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(children: [
                  Text(context.tr('goals_done'),
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () => widget.onFindBestDeal(g.title),
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: Text(context.tr('goals_find_deal')),
                  ),
                ]),
              ),
            ] else
              FilledButton.icon(
                onPressed: () => _showAddMoney(g),
                icon: const Icon(Icons.add),
                label: Text(context.tr('goals_add_money')),
              ),
          ],
        ),
      ),
    );
  }
}
