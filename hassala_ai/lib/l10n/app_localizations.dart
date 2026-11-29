import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';

/// ترجمات التطبيق — عربي (الافتراضي) / إنجليزي.
/// مغطية الشاشات الرئيسية والتنقّل. أي نص مش موجود هنا بيفضل عربي
/// (شوف تعليقات TODO في الشاشات) — الترجمة الكاملة لكل جملة لسه متعملتش.
class L10n {
  static const Map<String, Map<String, String>> _s = {
    'nav_home': {'ar': 'الرئيسية', 'en': 'Home'},
    'nav_scan': {'ar': 'مسح', 'en': 'Scan'},
    'nav_shop': {'ar': 'اشتري', 'en': 'Shop'},
    'nav_goals': {'ar': 'احوش', 'en': 'Save'},
    'nav_coach': {'ar': 'المستشار', 'en': 'Coach'},
    'language': {'ar': 'اللغة', 'en': 'Language'},
    'arabic': {'ar': 'العربية', 'en': 'Arabic'},
    'english': {'ar': 'الإنجليزية', 'en': 'English'},
    'refresh': {'ar': 'تحديث', 'en': 'Refresh'},
    'theme': {'ar': 'المظهر', 'en': 'Theme'},
    'theme_light': {'ar': 'فاتح', 'en': 'Light'},
    'theme_dark': {'ar': 'داكن', 'en': 'Dark'},
    'theme_system': {'ar': 'حسب النظام', 'en': 'System'},
    'retry': {'ar': 'حاول تاني', 'en': 'Try again'},
    'save': {'ar': 'احفظ', 'en': 'Save'},
    'cancel': {'ar': 'إلغاء', 'en': 'Cancel'},
    'add': {'ar': 'أضف', 'en': 'Add'},
    'delete': {'ar': 'امسح', 'en': 'Delete'},
    'close': {'ar': 'إغلاق', 'en': 'Close'},
    'search': {'ar': 'دوّر', 'en': 'Search'},
    'amount': {'ar': 'المبلغ', 'en': 'Amount'},
    'egp': {'ar': 'ج.م', 'en': 'EGP'},
    'no_deadline': {'ar': 'من غير ميعاد', 'en': 'No deadline'},
    // Dashboard
    'dash_spent': {'ar': 'مصاريف الشهر ده', 'en': 'Spent this month'},
    'dash_budget': {'ar': 'الميزانية', 'en': 'Budget'},
    'dash_remaining': {'ar': 'المتبقي', 'en': 'Remaining'},
    'dash_income': {'ar': 'الدخل', 'en': 'Income'},
    'dash_burn': {'ar': 'معدل صرفك اليومي', 'en': 'Daily burn rate'},
    'dash_allowed': {'ar': 'المسموح', 'en': 'Allowed'},
    'dash_top_cats': {'ar': 'أكتر فئات الصرف الشهر ده', 'en': 'Top spending categories'},
    'dash_recent': {'ar': 'آخر المعاملات', 'en': 'Recent transactions'},
    'dash_no_budget': {
      'ar': 'لسه محددتش ميزانية الشهر ده — ضيفها في جدول budgets في Supabase.',
      'en': 'No budget set for this month yet — add it in the budgets table in Supabase.'
    },
    'dash_no_tx': {
      'ar': 'لسه مفيش معاملات. صوّر فاتورة أو الصق رسالة بنك من شاشة «مسح» وابدأ.',
      'en': 'No transactions yet. Scan a receipt or paste a bank SMS from the Scan screen.'
    },
    'dash_my_cards': {'ar': 'بطاقاتي', 'en': 'My cards'},
    'dash_goals': {'ar': 'احوش لحاجة', 'en': 'Save for something'},
    'dash_day': {'ar': 'يوم', 'en': 'Day'},
    'dash_of': {'ar': 'من', 'en': 'of'},
    // Scan
    'scan_title': {'ar': 'مسح فاتورة / رسالة بنك', 'en': 'Scan receipt / bank SMS'},
    'scan_receipt': {'ar': '١) صوّر فاتورة', 'en': '1) Scan a receipt'},
    'scan_sms': {'ar': '٢) الصق رسالة بنك أو InstaPay', 'en': '2) Paste a bank or InstaPay SMS'},
    'scan_camera': {'ar': 'تصوير بالكاميرا', 'en': 'Take a photo'},
    'scan_gallery': {'ar': 'من المعرض', 'en': 'From gallery'},
    'scan_analyze': {'ar': 'حلّل الرسالة واحفظها', 'en': 'Analyze & save'},
    'scan_manual': {'ar': '٣) سجّل عملية يدويًا', 'en': '3) Record manually'},
    'scan_transfer': {'ar': 'سجّل تحويل', 'en': 'Record transfer'},
    'scan_withdrawal': {'ar': 'سجّل سحب', 'en': 'Record withdrawal'},
    'scan_to': {'ar': 'إلى / من', 'en': 'To / from'},
    'scan_card': {'ar': 'البطاقة (اختياري)', 'en': 'Card (optional)'},
    'scan_no_card': {'ar': 'من غير بطاقة', 'en': 'No card'},
    // Chat
    'chat_title': {'ar': 'المستشار المالي 🤖', 'en': 'Money Coach 🤖'},
    'chat_welcome': {
      'ar': 'أهلًا بيك في Money Radar 👋 أنا شايف مصاريفك الشهر ده كله. اسألني: صرفت كام على الأكل؟ أو: أوفّر إزاي لآخر الشهر؟',
      'en': 'Welcome to Money Radar 👋 I can see all your spending this month. Ask me: how much did I spend on food? Or: how can I save till the end of the month?'
    },
    'chat_hint': {
      'ar': 'اسأل بالعامية… مثال: بصرف كتير على الكافيهات؟',
      'en': 'Ask in your own words… e.g. do I spend too much on cafés?'
    },
    'chat_sug1': {'ar': 'صرفت كام الشهر ده؟', 'en': 'How much did I spend this month?'},
    'chat_sug2': {'ar': 'أكتر حاجة بصرف عليها إيه؟', 'en': 'What do I spend most on?'},
    'chat_sug3': {'ar': 'أوفّر إزاي لآخر الشهر؟', 'en': 'How can I save till month end?'},
    'chat_sug4': {'ar': 'معدل صرفي عامل إيه؟', 'en': 'How is my burn rate?'},
    // Cards
    'cards_title': {'ar': 'بطاقاتي', 'en': 'My cards'},
    'cards_empty': {
      'ar': 'لسه مضفتش بطاقات. ضيف بطاقتك أو محفظتك عشان المعاملات تتسجّل عليها أوتوماتيك.',
      'en': 'No cards yet. Add a card or wallet so transactions link to it automatically.'
    },
    'cards_add': {'ar': 'أضف بطاقة', 'en': 'Add card'},
    'cards_bank': {'ar': 'البنك / المحفظة', 'en': 'Bank / wallet'},
    'cards_type': {'ar': 'نوع البطاقة', 'en': 'Card type'},
    'cards_last4': {'ar': 'آخر 4 أرقام', 'en': 'Last 4 digits'},
    'cards_nickname': {'ar': 'اسم مختصر (اختياري)', 'en': 'Nickname (optional)'},
    'cards_type_debit': {'ar': 'خصم مباشر', 'en': 'Debit'},
    'cards_type_credit': {'ar': 'ائتمانية', 'en': 'Credit'},
    'cards_type_meezah': {'ar': 'ميزة', 'en': 'Meeza'},
    'cards_type_wallet': {'ar': 'محفظة إلكترونية', 'en': 'E-wallet'},
    // Goals
    'goals_title': {'ar': 'احوش لحاجة', 'en': 'Savings goals'},
    'goals_empty': {
      'ar': 'لسه مفيش أهداف. حدّد حاجة نفسك فيها وابدأ تحوّش لها.',
      'en': 'No goals yet. Pick something you want and start saving for it.'
    },
    'goals_add': {'ar': 'هدف جديد', 'en': 'New goal'},
    'goals_name': {'ar': 'اسم الحاجة', 'en': 'What are you saving for?'},
    'goals_target': {'ar': 'المبلغ المستهدف', 'en': 'Target amount'},
    'goals_deadline': {'ar': 'الميعاد (اختياري)', 'en': 'Deadline (optional)'},
    'goals_remaining': {'ar': 'فاضل', 'en': 'Remaining'},
    'goals_monthly': {'ar': 'حوّش كل شهر', 'en': 'Save per month'},
    'goals_add_money': {'ar': 'زود مبلغ', 'en': 'Add money'},
    'goals_done': {'ar': 'مبروك! جمعت المبلغ 🎉', 'en': 'Congrats! You reached your goal 🎉'},
    'goals_find_deal': {'ar': 'دوّر على أحسن سعر', 'en': 'Find the best deal'},
    // Shop
    'shop_title': {'ar': 'اشتري', 'en': 'Shop'},
    'shop_what': {'ar': 'عايز تشتري إيه؟', 'en': 'What do you want to buy?'},
    'shop_hint': {'ar': 'مثال: تلاجة، حذاء رياضي، موبايل…', 'en': 'e.g. fridge, running shoes, phone…'},
    'shop_city': {'ar': 'المدينة / المنطقة', 'en': 'City / area'},
    'shop_budget': {'ar': 'أقصى ميزانية (اختياري)', 'en': 'Max budget (optional)'},
    'shop_cheapest': {'ar': 'أرخص عرض', 'en': 'Cheapest'},
    'shop_empty': {
      'ar': 'اكتب الحاجة اللي عايزها فوق ودوّر — هجيبلك عروض وأرخص سعر وأقرب مكان.',
      'en': 'Type what you need above and search — I will bring offers, the cheapest price and the nearest place.'
    },
    'shop_no_results': {
      'ar': 'مفيش عروض مطابقة — جرّب كلمة تانية أو زوّد الميزانية.',
      'en': 'No matching offers — try another word or raise the budget.'
    },
  };

  static String t(String key, String lang) =>
      _s[key]?[lang] ?? _s[key]?['ar'] ?? key;
}

/// اختصار: context.tr('nav_home') — بيجيب الترجمة حسب اللغة الحالية.
extension L10nCtx on BuildContext {
  String tr(String key) => L10n.t(
      key, watch<LanguageProvider>().locale.languageCode);
}
