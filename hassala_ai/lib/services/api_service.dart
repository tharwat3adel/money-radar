import 'dart:io';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../models/card.dart';
import '../models/dashboard_data.dart';
import '../models/savings_goal.dart';
import '../models/shop_offer.dart';
import '../models/transaction.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class SmsResult {
  final bool saved;
  final AppTransaction? transaction;
  final String? reason;
  const SmsResult({required this.saved, this.transaction, this.reason});
}

class ReceiptResult {
  final AppTransaction transaction;
  final List<Map<String, dynamic>> items;
  const ReceiptResult({required this.transaction, required this.items});
}

class ApiService {
  ApiService({String? userId})
      : userId = userId ?? AppConfig.demoUserId,
        _dio = Dio(BaseOptions(
          baseUrl: AppConfig.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 60), // Gemini Vision بياخد وقت
        ));

  final String userId;
  final Dio _dio;

  String _friendlyError(DioException e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return 'مش قادر أوصل للسيرفر. اتأكد إن uvicorn شغّال وإن '
          'baseUrl صح (على المحاكي: 10.0.2.2).';
    }
    final data = e.response?.data;
    if (data is Map && data['detail'] != null) return data['detail'].toString();
    return 'حصلت مشكلة (${e.response?.statusCode ?? 'شبكة'}). جرّب تاني.';
  }

  Future<DashboardData> fetchDashboard() async {
    try {
      final r = await _dio.get('/dashboard/$userId');
      return DashboardData.fromJson(Map<String, dynamic>.from(r.data as Map));
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  Future<SmsResult> analyzeSms(String text, {String? sender}) async {
    try {
      final r = await _dio.post('/analyze-sms', data: {
        'user_id': userId,
        'text': text.trim(),
        if (sender != null && sender.isNotEmpty) 'sender': sender,
      });
      final data = Map<String, dynamic>.from(r.data as Map);
      final tx = data['transaction'];
      return SmsResult(
        saved: data['saved'] == true,
        reason: data['reason']?.toString(),
        transaction: tx == null
            ? null
            : AppTransaction.fromJson(Map<String, dynamic>.from(tx as Map)),
      );
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }
Future<ReceiptResult> analyzeReceipt(File image) async {
    try {
      final form = FormData.fromMap({
        'user_id': userId,
        'file': await MultipartFile.fromFile(
          image.path,
          filename: image.path.split(Platform.pathSeparator).last,
        ),
      });
      final r = await _dio.post('/analyze-receipt', data: form);
      final data = Map<String, dynamic>.from(r.data as Map);
      final items = ((data['items'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      return ReceiptResult(
        transaction: AppTransaction.fromJson(
            Map<String, dynamic>.from(data['transaction'] as Map)),
        items: items,
      );
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  Future<String> chat(String message) async {
    try {
      final r = await _dio.post('/chat',
          data: {'user_id': userId, 'message': message.trim()});
      final data = Map<String, dynamic>.from(r.data as Map);
      return (data['reply'] ?? '').toString();
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  // ---------- بطاقاتي ----------
  Future<List<UserCard>> fetchCards() async {
    try {
      final r = await _dio.get('/cards/$userId');
      final data = Map<String, dynamic>.from(r.data as Map);
      return ((data['cards'] as List?) ?? [])
          .map((e) => UserCard.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  Future<UserCard> addCard({
    required String bank,
    required String cardType,
    String? last4,
    String? nickname,
  }) async {
    try {
      final r = await _dio.post('/cards', data: {
        'user_id': userId,
        'bank': bank,
        'card_type': cardType,
        if (last4 != null && last4.isNotEmpty) 'last4': last4,
        if (nickname != null && nickname.isNotEmpty) 'nickname': nickname,
      });
      final data = Map<String, dynamic>.from(r.data as Map);
      return UserCard.fromJson(Map<String, dynamic>.from(data['card'] as Map));
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  Future<void> deleteCard(String cardId) async {
    try {
      await _dio.delete('/cards/$cardId');
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  // ---------- تحويل / سحب يدوي ----------
  Future<AppTransaction> manualTransaction({
    required String kind, // transfer | withdrawal
    required double amount,
    String? merchant,
    String? cardId,
    String? note,
  }) async {
    try {
      final r = await _dio.post('/manual-transaction', data: {
        'user_id': userId,
        'kind': kind,
        'amount': amount,
        if (merchant != null && merchant.isNotEmpty) 'merchant': merchant,
        if (cardId != null && cardId.isNotEmpty) 'card_id': cardId,
        if (note != null && note.isNotEmpty) 'note': note,
      });
      final data = Map<String, dynamic>.from(r.data as Map);
      return AppTransaction.fromJson(
          Map<String, dynamic>.from(data['transaction'] as Map));
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  // ---------- مساعد التسوّق ----------
  Future<ShopSearchResult> shopSearch({
    required String query,
    String city = 'القاهرة',
    double? maxBudget,
  }) async {
    try {
      final r = await _dio.post('/shop-search', data: {
        'user_id': userId,
        'query': query.trim(),
        'city': city.trim(),
        if (maxBudget != null) 'max_budget': maxBudget,
      });
      return ShopSearchResult.fromJson(Map<String, dynamic>.from(r.data as Map));
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  // ---------- أهداف التحويش ----------
  Future<List<SavingsGoal>> fetchGoals() async {
    try {
      final r = await _dio.get('/goals/$userId');
      final data = Map<String, dynamic>.from(r.data as Map);
      return ((data['goals'] as List?) ?? [])
          .map((e) => SavingsGoal.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  Future<SavingsGoal> addGoal({
    required String title,
    required double targetAmount,
    String? deadline,
  }) async {
    try {
      final r = await _dio.post('/goals', data: {
        'user_id': userId,
        'title': title,
        'target_amount': targetAmount,
        if (deadline != null) 'deadline': deadline,
      });
      final data = Map<String, dynamic>.from(r.data as Map);
      return SavingsGoal.fromJson(Map<String, dynamic>.from(data['goal'] as Map));
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  Future<SavingsGoal> addToGoal(String goalId, double amount) async {
    try {
      final r = await _dio.post('/goals/$goalId/add', data: {'amount': amount});
      final data = Map<String, dynamic>.from(r.data as Map);
      return SavingsGoal.fromJson(Map<String, dynamic>.from(data['goal'] as Map));
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }

  Future<void> deleteGoal(String goalId) async {
    try {
      await _dio.delete('/goals/$goalId');
    } on DioException catch (e) {
      throw ApiException(_friendlyError(e));
    }
  }
} // نهاية ApiService
