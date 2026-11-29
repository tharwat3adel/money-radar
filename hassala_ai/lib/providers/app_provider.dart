import 'package:flutter/foundation.dart';
import '../models/dashboard_data.dart';
import '../services/api_service.dart';

class AppProvider extends ChangeNotifier {
  AppProvider(this.api);
  final ApiService api;

  DashboardData? dashboard;
  bool loading = false;
  String? error;

  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      dashboard = await api.fetchDashboard();
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'حصلت مشكلة غير متوقعة. جرّب تاني.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
