import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../l10n/app_localizations.dart';
import '../models/dashboard_data.dart';
import '../models/transaction.dart';
import '../providers/app_provider.dart';
import '../providers/language_provider.dart';
import '../providers/theme_provider.dart';
import '../services/api_service.dart';
import '../widgets/animated_progress_bar.dart';
import '../widgets/category_chart.dart';
import 'cards_screen.dart';
import 'goals_screen.dart';
import 'shop_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.api});
  final ApiService api;

  static String _fmt(double v, String lang) =>
      '${NumberFormat.decimalPattern(lang == 'ar' ? 'ar_EG' : 'en').format(v)}'
      ' ${lang == 'ar' ? AppConfig.currency : 'EGP'}';

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Money Radar'),
        actions: [
          // زرار المظهر: بيبدّل فاتح ← داكن ← حسب النظام، وبيعرض الوضع الحالي
          Consumer<ThemeProvider>(
            builder: (context, theme, _) => IconButton(
              icon: Icon(theme.mode == ThemeMode.dark
                  ? Icons.light_mode
                  : theme.mode == ThemeMode.light
                      ? Icons.dark_mode
                      : Icons.brightness_auto),
              tooltip: context.tr('theme'),
              onPressed: () async {
                final next = await theme.cycle();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.tr(switch (next) {
                        ThemeMode.light => 'theme_light',
                        ThemeMode.dark => 'theme_dark',
                        ThemeMode.system => 'theme_system',
                      })),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
          ),
          // قايمة المظهر: التلات اختيارات صراحة
          PopupMenuButton<ThemeMode>(
            icon: const Icon(Icons.brightness_6),
            tooltip: context.tr('theme'),
            onSelected: (mode) =>
                context.read<ThemeProvider>().setMode(mode),
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: ThemeMode.light,
                  child: Text(context.tr('theme_light'))),
              PopupMenuItem(
                  value: ThemeMode.dark,
                  child: Text(context.tr('theme_dark'))),
              PopupMenuItem(
                  value: ThemeMode.system,
                  child: Text(context.tr('theme_system'))),
            ],
          ),
          PopupMenuButton<Locale>(
            icon: const Icon(Icons.language),
            tooltip: context.tr('language'),
            onSelected: (loc) =>
                context.read<LanguageProvider>().setLocale(loc),
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: const Locale('ar'),
                  child: Text(context.tr('arabic'))),
              PopupMenuItem(
                  value: const Locale('en'),
                  child: Text(context.tr('english'))),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: context.tr('refresh'),
            onPressed: p.loading ? null : () => p.refresh(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => p.refresh(),
        child: _body(context, p),
      ),
    );
  }

  Widget _body(BuildContext context, AppProvider p) {
    if (p.loading && p.dashboard == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (p.error != null && p.dashboard == null) {
      return ListView(children: [
        const SizedBox(height: 120),
        Icon(Icons.cloud_off, size: 48,
            color: Theme.of(context).colorScheme.error),
        const SizedBox(height: 12),
        Center(child: Text(p.error!, textAlign: TextAlign.center)),
        const SizedBox(height: 12),
        Center(
          child: FilledButton(
              onPressed: () => p.refresh(), child: const Text('حاول تاني')),
        ),
      ]);
    }
    final d = p.dashboard!;
    final lang = Localizations.localeOf(context).languageCode;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _summaryCard(context, d, lang),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CardsScreen(api: api))),
              icon: const Icon(Icons.credit_card),
              label: Text(context.tr('dash_my_cards')),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => GoalsScreen(
                            api: api,
                            onFindBestDeal: (q) => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        ShopScreen(api: api, initialQuery: q))),
                          ))),
              icon: const Icon(Icons.savings_outlined),
              label: Text(context.tr('dash_goals')),
            ),
          ),
        ]),
        if (d.overBurnRate) ...[
          const SizedBox(height: 12),
          FadeSlideIn(child: _burnAlert(context, d, lang)),
        ],
        const SizedBox(height: 20),
        Text(context.tr('dash_top_cats'),
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: CategoryChart(byCategory: d.byCategory),
          ),
        ),
        const SizedBox(height: 20),
        Text(context.tr('dash_recent'),
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (d.recent.isEmpty)
          Text(context.tr('dash_no_tx'))
        else
          ...d.recent.map((t) => _txTile(context, t, lang)),
      ],
    );
  }
Widget _summaryCard(BuildContext context, DashboardData d, String lang) {
    final ratio = d.budgetUsedRatio;
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('dash_spent'),
              style: Theme.of(context).textTheme.titleSmall),
          Text(_fmt(d.spent, lang),
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          if (d.budgetLimit != null && ratio != null) ...[
            AnimatedProgressBar(value: ratio),
            const SizedBox(height: 8),
            Text('${context.tr('dash_budget')}: ${_fmt(d.budgetLimit!, lang)}  •  '
                '${context.tr('dash_remaining')}: ${_fmt(d.remaining ?? 0, lang)}'),
          ] else
            Text(context.tr('dash_no_budget')),
          const SizedBox(height: 4),
          Text('${context.tr('dash_income')}: ${_fmt(d.income, lang)}  •  '
              '${context.tr('dash_day')} ${d.daysPassed} ${context.tr('dash_of')} ${d.daysInMonth}'),
          Text('${context.tr('dash_burn')}: ${_fmt(d.burnRatePerDay, lang)}'
              '${d.allowedPerDay != null ? '  •  ${context.tr('dash_allowed')}: ${_fmt(d.allowedPerDay!, lang)}' : ''}'),
        ]),
      ),
    );
  }

  /// كارت التحذير الاستباقي — بيظهر بس لما over_burn_rate = true من السيرفر.
  Widget _burnAlert(BuildContext context, DashboardData d, String lang) {
    final over = d.burnRatePerDay - (d.allowedPerDay ?? 0);
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        leading: const Icon(Icons.warning_amber_rounded),
        // TODO: ترجمة نص تنبيه الـ burn-rate للإنجليزية (لسه عربي بس).
        title: const Text('خد بالك: بتجري أسرع من ميزانيتك 🔥'),
        subtitle: Text(
          'معدل صرفك ${_fmt(d.burnRatePerDay, lang)} في اليوم، والمسموح '
          '${_fmt(d.allowedPerDay ?? 0, lang)} — يعني زيادة ${_fmt(over, lang)} كل يوم. '
          'لو كمّلت كده هتخلّص الميزانية قبل آخر الشهر. '
          'اسأل المستشار: «أوفّر إزاي الشهر ده؟»',
        ),
      ),
    );
  }

  Widget _txTile(BuildContext context, AppTransaction t, String lang) {
    final date = t.occurredAt == null
        ? ''
        : DateFormat('d MMM', lang == 'ar' ? 'ar_EG' : 'en')
            .format(t.occurredAt!);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(t.isExpense
              ? Icons.arrow_upward
              : Icons.arrow_downward),
        ),
        title: Text(t.merchant ?? t.sourceRef ?? categoryAr(t.category)),
        subtitle: Text('${categoryAr(t.category)}'
            '${t.cardNickname != null ? '  •  💳 ${t.cardNickname}' : ''}'
            '${date.isEmpty ? '' : '  •  $date'}'),
        trailing: Text(
          '${t.isExpense ? '-' : '+'} ${_fmt(t.amount, lang)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: t.isExpense
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
} // نهاية DashboardScreen
