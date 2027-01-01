class SubscriptionPlanModel {
  final int id;
  final String code;
  final String name;
  final double priceUsd;
  final int durationDays;

  const SubscriptionPlanModel({
    required this.id,
    required this.code,
    required this.name,
    required this.priceUsd,
    required this.durationDays,
  });

  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlanModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      priceUsd: (json['priceUsd'] as num?)?.toDouble() ?? 0.0,
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 0,
    );
  }
}

class CreatePayPalOrderResult {
  final String orderId;
  final String approvalUrl;
  final double amountUsd;
  final String planCode;

  const CreatePayPalOrderResult({
    required this.orderId,
    required this.approvalUrl,
    required this.amountUsd,
    required this.planCode,
  });

  factory CreatePayPalOrderResult.fromJson(Map<String, dynamic> json) {
    return CreatePayPalOrderResult(
      orderId: json['orderId'] as String? ?? '',
      approvalUrl: json['approvalUrl'] as String? ?? '',
      amountUsd: (json['amountUsd'] as num?)?.toDouble() ?? 0.0,
      planCode: json['planCode'] as String? ?? '',
    );
  }
}

class PaymentReceiptModel {
  final String? receiptCode;
  final String planCode;
  final double amountUsd;
  final String method;
  final String? payPalCaptureId;
  final DateTime? paidAt;
  final DateTime? validUntil;
  final String status;

  const PaymentReceiptModel({
    this.receiptCode,
    required this.planCode,
    required this.amountUsd,
    required this.method,
    this.payPalCaptureId,
    this.paidAt,
    this.validUntil,
    required this.status,
  });

  factory PaymentReceiptModel.fromJson(Map<String, dynamic> json) {
    return PaymentReceiptModel(
      receiptCode: json['receiptCode'] as String?,
      planCode: json['planCode'] as String? ?? '',
      amountUsd: (json['amountUsd'] as num?)?.toDouble() ?? 0.0,
      method: json['method'] as String? ?? '',
      payPalCaptureId: json['payPalCaptureId'] as String?,
      paidAt: json['paidAt'] != null
          ? DateTime.tryParse(json['paidAt'] as String)
          : null,
      validUntil: json['validUntil'] != null
          ? DateTime.tryParse(json['validUntil'] as String)
          : null,
      status: json['status'] as String? ?? '',
    );
  }
}
