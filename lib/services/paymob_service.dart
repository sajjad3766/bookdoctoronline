import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';

class PaymobService {
  static const String baseUrl = 'https://pakistan.paymob.com/api';

  // Helper check for Simulation Mode
  bool get isSimulationMode {
    return AppConstants.paymobApiKey.contains('YOUR_PAYMOB_API_KEY') ||
        AppConstants.paymobApiKey.isEmpty ||
        AppConstants.paymobCardIntegrationId.contains('YOUR_PAYMOB_CARD_INTEGRATION_ID') ||
        AppConstants.paymobWalletIntegrationId.contains('YOUR_PAYMOB_WALLET_INTEGRATION_ID') ||
        AppConstants.paymobIframeId.contains('YOUR_PAYMOB_IFRAME_ID');
  }

  // 1. Authenticate with Paymob
  Future<String?> getAuthToken() async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/tokens'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'api_key': AppConstants.paymobApiKey,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['token'] as String;
      } else {
        debugPrint('Paymob Auth Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('Paymob Auth Exception: $e');
      return null;
    }
  }

  // 2. Register Order
  Future<int?> createOrder({
    required String authToken,
    required double amount,
    required String currency,
  }) async {
    try {
      // Amount must be in cents/piasters
      final amountInCents = (amount * 100).toInt();

      final response = await http.post(
        Uri.parse('$baseUrl/ecommerce/orders'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'auth_token': authToken,
          'delivery_needed': 'false',
          'amount_cents': amountInCents.toString(),
          'currency': currency,
          'items': [],
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['id'] as int;
      } else {
        debugPrint('Paymob Order Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('Paymob Order Exception: $e');
      return null;
    }
  }

  // 3. Generate Payment Key
  Future<String?> getPaymentKey({
    required String authToken,
    required int orderId,
    required double amount,
    required String currency,
    required String integrationId,
    required String email,
    required String phone,
    required String firstName,
    required String lastName,
  }) async {
    try {
      final amountInCents = (amount * 100).toInt();

      // Clean billing data formats
      final cleanFirstName = firstName.trim().isEmpty ? 'Patient' : firstName.trim();
      final cleanLastName = lastName.trim().isEmpty ? 'User' : lastName.trim();
      final cleanPhone = phone.trim().isEmpty ? '03001234567' : phone.trim();
      final cleanEmail = email.trim().isEmpty ? 'patient@example.com' : email.trim();

      final response = await http.post(
        Uri.parse('$baseUrl/acceptance/payment_keys'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'auth_token': authToken,
          'amount_cents': amountInCents.toString(),
          'expiration': 3600,
          'order_id': orderId.toString(),
          'billing_data': {
            'apartment': 'NA',
            'email': cleanEmail,
            'floor': 'NA',
            'first_name': cleanFirstName,
            'street': 'NA',
            'building': 'NA',
            'phone_number': cleanPhone,
            'shipping_method': 'NA',
            'postal_code': 'NA',
            'city': 'Karachi',
            'country': 'PK',
            'last_name': cleanLastName,
            'state': 'NA',
          },
          'currency': currency,
          'integration_id': int.tryParse(integrationId) ?? 0,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['token'] as String;
      } else {
        debugPrint('Paymob Payment Key Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('Paymob Payment Key Exception: $e');
      return null;
    }
  }

  // 4. Request wallet redirection (EasyPaisa/JazzCash)
  Future<String?> getWalletRedirectionUrl({
    required String paymentKey,
    required String walletNumber,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/acceptance/payments/pay'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'source': {
            'identifier': walletNumber,
            'subtype': 'WALLET',
          },
          'payment_token': paymentKey,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        // Redirection URL is located in either data['redirection_url'] or data['redirection_url']
        return data['redirection_url'] as String?;
      } else {
        debugPrint('Paymob Wallet Redirection Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('Paymob Wallet Redirection Exception: $e');
      return null;
    }
  }

  // Construct iframe URL for card payment
  String getCardIframeUrl(String paymentKey) {
    return 'https://pakistan.paymob.com/api/acceptance/iframes/${AppConstants.paymobIframeId}?payment_token=$paymentKey';
  }
}
