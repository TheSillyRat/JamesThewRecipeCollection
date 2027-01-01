enum SubscriptionPlan { monthly, yearly }

enum PaymentMethod { creditCard, eWallet }

class PaymentTransaction {
  final String receiptId;
  final SubscriptionPlan plan;
  final double amount;
  final PaymentMethod method;
  final String maskedSource;
  final String status;
  final DateTime paidAt;
  final DateTime validUntil;

  PaymentTransaction({
    required this.receiptId,
    required this.plan,
    required this.amount,
    required this.method,
    required this.maskedSource,
    required this.status,
    required this.paidAt,
    required this.validUntil,
  });

  Map<String, dynamic> toJson() => {
    'receiptId': receiptId,
    'plan': plan.name,
    'amount': amount,
    'method': method.name,
    'maskedSource': maskedSource,
    'status': status,
    'paidAt': paidAt.toIso8601String(),
    'validUntil': validUntil.toIso8601String(),
  };

  factory PaymentTransaction.fromJson(Map<String, dynamic> json) {
    return PaymentTransaction(
      receiptId: json['receiptId'] as String,
      plan: SubscriptionPlan.values.firstWhere((e) => e.name == json['plan']),
      amount: (json['amount'] as num).toDouble(),
      method: PaymentMethod.values.firstWhere((e) => e.name == json['method']),
      maskedSource: json['maskedSource'] as String,
      status: json['status'] as String,
      paidAt: DateTime.parse(json['paidAt'] as String),
      validUntil: DateTime.parse(json['validUntil'] as String),
    );
  }
}
