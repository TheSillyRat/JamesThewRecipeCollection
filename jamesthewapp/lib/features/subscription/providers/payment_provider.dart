import 'package:flutter/material.dart';

import '../data/repositories/payment_repository.dart';
import '../data/models/payment_models.dart';

class PaymentProvider extends ChangeNotifier {
  final IPaymentRepository _repository;

  PaymentProvider(this._repository);

  List<SubscriptionPlanModel> _plans = [];
  String? _selectedPlanCode;
  List<PaymentReceiptModel> _history = [];
  PaymentReceiptModel? _lastReceipt;

  bool _isLoadingPlans = false;
  bool _isCreatingOrder = false;
  bool _isCapturingOrder = false;
  bool _isLoadingHistory = false;
  String? _errorMessage;

  List<SubscriptionPlanModel> get plans => List.unmodifiable(_plans);
  String? get selectedPlanCode => _selectedPlanCode;
  List<PaymentReceiptModel> get history => List.unmodifiable(_history);
  PaymentReceiptModel? get lastReceipt => _lastReceipt;

  bool get isLoadingPlans => _isLoadingPlans;
  bool get isCreatingOrder => _isCreatingOrder;
  bool get isCapturingOrder => _isCapturingOrder;
  bool get isLoadingHistory => _isLoadingHistory;
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void selectPlan(String code) {
    if (_selectedPlanCode != code) {
      _selectedPlanCode = code;
      notifyListeners();
    }
  }

  Future<void> loadPlans() async {
    _isLoadingPlans = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _plans = await _repository.getPlans();
      if (_plans.isNotEmpty && _selectedPlanCode == null) {
        _selectedPlanCode = _plans.first.code;
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoadingPlans = false;
      notifyListeners();
    }
  }

  Future<CreatePayPalOrderResult?> createPayPalOrder() async {
    if (_isCreatingOrder || _isCapturingOrder) return null;
    if (_selectedPlanCode == null) {
      _errorMessage = "Please select a plan first.";
      notifyListeners();
      return null;
    }

    _isCreatingOrder = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.createOrder(_selectedPlanCode!);
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isCreatingOrder = false;
      notifyListeners();
    }
  }

  Future<bool> capturePayPalOrder(String orderId) async {
    if (_isCapturingOrder) return false;

    _isCapturingOrder = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _lastReceipt = await _repository.captureOrder(orderId);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isCapturingOrder = false;
      notifyListeners();
    }
  }

  Future<void> cancelPayPalOrder(String orderId) async {
    try {
      await _repository.cancelOrder(orderId);
    } catch (e) {
      debugPrint("Failed to cancel order: $e");
    }
  }

  Future<void> loadHistory() async {
    _isLoadingHistory = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _history = await _repository.getHistory();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }
}
