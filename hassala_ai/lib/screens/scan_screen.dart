import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/card.dart';
import '../providers/app_provider.dart';
import '../services/api_service.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.api});
  final ApiService api;
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _picker = ImagePicker();
  final _smsCtrl = TextEditingController();
  File? _image;
  bool _busyReceipt = false;
  bool _busySms = false;
  bool _busyManual = false;
  List<UserCard> _cards = [];
  String? _result;

  @override
  void initState() {
    super.initState();
    widget.api.fetchCards().then((c) {
      if (mounted) setState(() => _cards = c);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _smsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndAnalyze(ImageSource source) async {
    final x = await _picker.pickImage(
        source: source, imageQuality: 85, maxWidth: 1600);
    if (x == null) return;
    setState(() {
      _image = File(x.path);
      _busyReceipt = true;
      _result = null;
    });
    try {
      final res = await widget.api.analyzeReceipt(_image!);
      final itemsText = res.items
          .map((i) => '• ${i['name']} — ${i['total_price']} ج.م')
          .join('\n');
      setState(() => _result =
          'اتحفظت فاتورة ${res.transaction.merchant ?? ''} '
          'بإجمالي ${res.transaction.amount} ج.م ✅\n$itemsText');
      if (mounted) context.read<AppProvider>().refresh();
    } on ApiException catch (e) {
      setState(() => _result = e.message);
    } finally {
      if (mounted) setState(() => _busyReceipt = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('scan_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(context.tr('scan_receipt'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text('فاتورة سوبر ماركت أو كافيه (عربي أو إنجليزي) — '
              'الذكاء الاصطناعي هيطلع كل صنف وسعره وتصنيفه لوحده.'),
          const SizedBox(height: 12),
          if (_image != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(_image!, height: 200, fit: BoxFit.cover),
            ),
            const SizedBox(height: 12),
          ],
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _busyReceipt
                    ? null
                    : () => _pickAndAnalyze(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: Text(context.tr('scan_camera')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busyReceipt
                    ? null
                    : () => _pickAndAnalyze(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(context.tr('scan_gallery')),
              ),
            ),
          ]),
          if (_busyReceipt) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            const Center(child: Text('بحلّل الفاتورة بـ Gemini Vision…')),
          ],
          const Divider(height: 40),
          _smsSection(context),
          const Divider(height: 40),
          _manualSection(context),
          if (_result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SelectableText(_result!),
              ),
            ),
          ],
        ],
      ),
    );
  }
Widget _smsSection(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('scan_sms'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      const Text('على Android الرسائل بتوصل أوتوماتيك من البنوك والمحافظ '
          'المعروفة. وللتجربة الفورية في الـ Demo، الصق أي رسالة هنا:'),
      const SizedBox(height: 12),
      TextField(
        controller: _smsCtrl,
        maxLines: 5,
        textDirection: TextDirection.rtl,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          hintText: 'مثال: تم خصم 350.00 جنيه من حسابك لدى البنك الأهلي '
              'المصري لصالح Carrefour Egypt…',
          suffixIcon: IconButton(
            icon: const Icon(Icons.paste),
            tooltip: 'لصق من الحافظة',
            onPressed: () async {
              final data = await Clipboard.getData('text/plain');
              if (data?.text != null) _smsCtrl.text = data!.text!;
            },
          ),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        ActionChip(
          label: const Text('جرّب رسالة InstaPay جاهزة'),
          onPressed: () => _smsCtrl.text =
              'تم تحويل 500.00 جنيه بنجاح عبر InstaPay إلى أحمد محمد. '
              'رقم العملية 88412093. رصيدك الحالي 8,250.00 جنيه.',
        ),
        ActionChip(
          label: const Text('جرّب رسالة فودافون كاش'),
          onPressed: () => _smsCtrl.text =
              'تم استلام 1,200 جنيه من 0100xxxxxxx على فودافون كاش. '
              'رصيد محفظتك الحالي 3,400 جنيه.',
        ),
      ]),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _busySms ? null : _submitSms,
          icon: _busySms
              ? const SizedBox(
                  width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.analytics_outlined),
          label: Text(context.tr('scan_analyze')),
        ),
      ),
    ]);
  }

  Widget _manualSection(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('scan_manual'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            onPressed:
                _busyManual ? null : () => _showManualDialog('transfer'),
            icon: const Icon(Icons.swap_horiz),
            label: Text(context.tr('scan_transfer')),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed:
                _busyManual ? null : () => _showManualDialog('withdrawal'),
            icon: const Icon(Icons.atm_outlined),
            label: Text(context.tr('scan_withdrawal')),
          ),
        ),
      ]),
    ]);
  }

  void _showManualDialog(String kind) {
    final amountCtrl = TextEditingController();
    final toCtrl = TextEditingController();
    String? cardId;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(context.tr(kind == 'transfer'
              ? 'scan_transfer'
              : 'scan_withdrawal')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                decoration: InputDecoration(
                    labelText: context.tr('amount'), suffixText: 'ج.م'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: toCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('scan_to'),
                    hintText: 'أحمد محمد / ATM'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: cardId,
                decoration: InputDecoration(
                    labelText: context.tr('scan_card')),
                items: [
                  DropdownMenuItem<String?>(
                      value: null, child: Text(context.tr('scan_no_card'))),
                  ..._cards.map((c) => DropdownMenuItem<String?>(
                      value: c.id, child: Text(c.displayName))),
                ],
                onChanged: (v) => setDlg(() => cardId = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('cancel'))),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount <= 0) return;
                setState(() => _busyManual = true);
                try {
                  final tx = await widget.api.manualTransaction(
                    kind: kind,
                    amount: amount,
                    merchant: toCtrl.text.trim(),
                    cardId: cardId,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  setState(() => _result =
                      'اتسجّلت ✅ ${tx.amount} ج.م — ${tx.merchant ?? ''}');
                  if (mounted) context.read<AppProvider>().refresh();
                } on ApiException catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(e.message)));
                  }
                } finally {
                  if (mounted) setState(() => _busyManual = false);
                }
              },
              child: Text(context.tr('save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitSms() async {
    final text = _smsCtrl.text.trim();
    if (text.length < 10) {
      setState(() => _result = 'الصق نص الرسالة كامل الأول.');
      return;
    }
    setState(() {
      _busySms = true;
      _result = null;
    });
    try {
      final res = await widget.api.analyzeSms(text);
      if (!res.saved) {
        setState(() => _result =
            'الرسالة دي مش باينة عملية مالية (reason: ${res.reason ?? '-'}). '
            'جرّب رسالة خصم أو إيداع أو تحويل.');
      } else {
        final t = res.transaction!;
        setState(() => _result =
            'اتحفظت ✅ ${t.isExpense ? 'مصروف' : 'دخل'}: '
            '${t.amount} ج.م — ${t.merchant ?? ''} '
            '(${t.sourceRef ?? 'رسالة بنكية'})');
        if (mounted) context.read<AppProvider>().refresh();
      }
    } on ApiException catch (e) {
      setState(() => _result = e.message);
    } finally {
      if (mounted) setState(() => _busySms = false);
    }
  }
} // نهاية ScanScreen
