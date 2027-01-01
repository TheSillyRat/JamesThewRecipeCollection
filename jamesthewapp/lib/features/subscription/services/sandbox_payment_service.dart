class SandboxPaymentService {
  Future<String?> simulateCardPayment({
    required String cardNumber,
    required String mmYy,
    required String cvv,
  }) async {
    await Future.delayed(const Duration(milliseconds: 1200));

    final cleanCard = cardNumber.replaceAll(' ', '');

    if (cleanCard == '4000000000000002') {
      return 'Insufficient funds — Card declined';
    }
    if (cleanCard == '4000000000000069') {
      return 'Card expired or rejected by issuer';
    }

    if (cleanCard.length < 13 || cleanCard.length > 19) {
      return 'Invalid card number';
    }

    if (!_luhnCheck(cleanCard)) {
      return 'Invalid card number (checksum failed)';
    }

    if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(mmYy)) {
      return 'Invalid expiry date format (MM/YY)';
    }

    if (cvv.length != 3) {
      return 'Invalid CVV';
    }

    return null; // Success
  }

  Future<bool> simulateWalletOtp(String otp) async {
    await Future.delayed(const Duration(milliseconds: 1200));
    return otp == '123456';
  }

  bool _luhnCheck(String cardNumber) {
    int sum = 0;
    bool alternate = false;
    for (int i = cardNumber.length - 1; i >= 0; i--) {
      int n = int.parse(cardNumber.substring(i, i + 1));
      if (alternate) {
        n *= 2;
        if (n > 9) {
          n = (n % 10) + 1;
        }
      }
      sum += n;
      alternate = !alternate;
    }
    return (sum % 10 == 0);
  }
}
