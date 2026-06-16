import 'package:flutter/material.dart';

class AppConstants {
  // App Text Strings
  static const String appName = 'BookDoctor Online';
  static const String patientRole = 'patient';
  static const String doctorRole = 'doctor';
  static const String adminRole = 'admin';

  // Theme Colors
  static const Color primaryColor = Color(0xFF0D9488); // Teal
  static const Color secondaryColor = Color(0xFFF59E0B); // Amber
  static const Color backgroundColorLight = Color(0xFFF8FAFC);
  static const Color backgroundColorDark = Color(0xFF0F172A);
  static const Color cardColorLight = Colors.white;
  static const Color cardColorDark = Color(0xFF1E293B);

  // Styling
  static const double defaultPadding = 16.0;
  static const double borderRadius = 12.0;

  // Stripe & Agora Configuration Placeholders
  static const String stripePublishableKey = 'pk_test_YOUR_STRIPE_PUBLISHABLE_KEY';
  static const String stripeSecretKey = 'sk_test_YOUR_STRIPE_SECRET_KEY'; // For demo sandbox direct HTTP calls
  static const String agoraAppId = '31bcb3454d8a448c82a054b7d1428766';
  static const String agoraTokenServerUrl = 'https://your-agora-token-server.example.com';

  // Paymob Configuration (Pakistan)
  static const String paymobApiKey = 'YOUR_PAYMOB_API_KEY';
  static const String paymobCardIntegrationId = 'YOUR_PAYMOB_CARD_INTEGRATION_ID';
  static const String paymobWalletIntegrationId = 'YOUR_PAYMOB_WALLET_INTEGRATION_ID';
  static const String paymobIframeId = 'YOUR_PAYMOB_IFRAME_ID';

  // Specialties
  static const List<String> specialties = [
    'General Physician',
    'Cardiologist',
    'Gynecologist',
    'Dermatologist',
    'Pediatrician',
    'Orthopedic',
    'Neurologist',
    'Psychiatrist',
  ];

  // Cities
  static const List<String> cities = [
    'Karachi',
    'Lahore',
    'Islamabad',
    'Rawalpindi',
    'Faisalabad',
    'Multan',
    'Peshawar',
    'Quetta',
  ];
}
