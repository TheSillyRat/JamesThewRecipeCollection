import '../../../../services/network/base_client.dart';
import '../models/payment_models.dart';

abstract class IPaymentRepository {
  Future<List<SubscriptionPlanModel>> getPlans();
  Future<CreatePayPalOrderResult> createOrder(String planCode);
  Future<PaymentReceiptModel> captureOrder(String orderId);
  Future<void> cancelOrder(String orderId);
  Future<List<PaymentReceiptModel>> getHistory();
}

class PaymentRepository implements IPaymentRepository {
  final BaseClient _client;

  PaymentRepository(this._client);

  static const String paypalReturnUrl = 'https://jamesthew.app/paypal/success';
  static const String paypalCancelUrl = 'https://jamesthew.app/paypal/cancel';

  @override
  Future<List<SubscriptionPlanModel>> getPlans() async {
    final raw = await _client.get('/payments/plans');
    if (raw is List) {
      return raw
          .map(
            (e) => SubscriptionPlanModel.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    }
    return [];
  }

  @override
  Future<CreatePayPalOrderResult> createOrder(String planCode) async {
    final raw = await _client.post(
      '/payments/create-order',
      data: {'planCode': planCode},
    );
    return CreatePayPalOrderResult.fromJson(
      Map<String, dynamic>.from(raw as Map),
    );
  }

  @override
  Future<PaymentReceiptModel> captureOrder(String orderId) async {
    final raw = await _client.post(
      '/payments/capture-order',
      data: {'orderId': orderId},
    );
    return PaymentReceiptModel.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    await _client.post('/payments/cancel-order', data: {'orderId': orderId});
  }

  @override
  Future<List<PaymentReceiptModel>> getHistory() async {
    final raw = await _client.get('/payments/history');
    if (raw is List) {
      return raw
          .map(
            (e) => PaymentReceiptModel.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    }
    return [];
  }
}
