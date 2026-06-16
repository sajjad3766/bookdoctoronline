import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';

class PaymentService {
  bool _initialized = false;

  Future<void> initStripe() async {
    if (_initialized) return;
    try {
      Stripe.publishableKey = AppConstants.stripePublishableKey;
      await Stripe.instance.applySettings();
      _initialized = true;
      debugPrint("Stripe SDK initialized.");
    } catch (e) {
      debugPrint("Failed to initialize Stripe: $e");
    }
  }

  // Creates a PaymentIntent by communicating directly with Stripe API (for Sandbox mode testing)
  Future<Map<String, dynamic>?> createPaymentIntent(double amount, String currency) async {
    try {
      final Map<String, dynamic> body = {
        'amount': (amount * 100).toInt().toString(), // Stripe amount in cents
        'currency': currency,
        'payment_method_types[]': 'card',
      };

      final response = await http.post(
        Uri.parse('https://api.stripe.com/v1/payment_intents'),
        headers: {
          'Authorization': 'Bearer ${AppConstants.stripeSecretKey}',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: body,
      );

      if (response.statusCode == 200) {
        return json.decode(response.statusCode == 200 ? response.body : '');
      } else {
        debugPrint("Stripe API error: ${response.body}");
        return null;
      }
    } catch (e) {
      debugPrint("Error creating PaymentIntent: $e");
      return null;
    }
  }

  // Real Stripe Payment Sheet presentation
  Future<bool> processPayment({
    required double amount,
    required String currency,
    required String customerEmail,
    required String customerName,
  }) async {
    try {
      await initStripe();

      // If Stripe keys are placeholder or client is not configured, fallback to virtual payment modal
      if (AppConstants.stripePublishableKey.contains('YOUR_STRIPE_PUBLISHABLE_KEY') ||
          AppConstants.stripeSecretKey.contains('YOUR_STRIPE_SECRET_KEY')) {
        debugPrint("Stripe placeholder keys detected. Falling back to sandbox virtual payment sheet.");
        await Future.delayed(const Duration(seconds: 2)); // Simulate processing delay
        return true; // Virtual payment success
      }

      // 1. Create payment intent
      final paymentIntentData = await createPaymentIntent(amount, currency);
      if (paymentIntentData == null) {
        throw Exception("Could not retrieve client secret from Stripe");
      }

      final clientSecret = paymentIntentData['client_secret'];

      // 2. Initialize Payment Sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'BookDoctor Online',
          style: ThemeMode.light,
          billingDetails: BillingDetails(
            email: customerEmail,
            name: customerName,
          ),
        ),
      );

      // 3. Display Payment Sheet
      await Stripe.instance.presentPaymentSheet();
      debugPrint("Stripe payment completed successfully.");
      return true;
    } catch (e) {
      if (e is StripeException) {
        debugPrint("Stripe error: ${e.error.localizedMessage}");
      } else {
        debugPrint("Generic payment processing error: $e");
      }
      return false;
    }
  }
}
