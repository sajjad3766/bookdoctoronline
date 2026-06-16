import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../models/appointment_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/appointment_provider.dart';
import '../../services/paymob_service.dart';
import 'paymob_checkout_screen.dart';
import '../../widgets/custom_button.dart';
import 'my_appointments_screen.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final AppointmentModel appointment;

  const PaymentScreen({
    super.key,
    required this.appointment,
  });

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  final _paymobService = PaymobService();
  bool _isLoading = false;
  String _paymentMethod = 'card'; // 'card', 'wallet', or 'qr'
  final _walletNumberController = TextEditingController();
  final _tidController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _walletNumberController.dispose();
    _tidController.dispose();
    super.dispose();
  }

  Future<void> _handlePayment() async {
    final patient = ref.read(authProvider).value;
    if (patient == null) return;

    if (!patient.isSubscriptionActive) {
      if (_paymentMethod == 'wallet' || _paymentMethod == 'qr') {
        if (!_formKey.currentState!.validate()) {
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      final isSubscribed = patient.isSubscriptionActive;
      bool paymentSuccess = false;

      if (isSubscribed) {
        // Corporate subscription: bypass payment sheet entirely
        debugPrint("Bypassing Payment for subscription active account.");
        await Future.delayed(const Duration(milliseconds: 1500));
        paymentSuccess = true;
      } else if (_paymentMethod == 'qr') {
        // Manual static QR code payment
        debugPrint("Manual EasyPaisa QR checkout initiated with TID: ${_tidController.text}");
        await Future.delayed(const Duration(milliseconds: 1500)); // Simulate validation delay
        paymentSuccess = true;
      } else {
        // Run Paymob or Simulation
        if (_paymobService.isSimulationMode) {
          debugPrint("Paymob simulation mode active.");
          
          // Show a dialog informing the user about simulation
          if (mounted) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => AlertDialog(
                title: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppConstants.secondaryColor),
                    SizedBox(width: 8),
                    Text('Paymob Sandbox Mode'),
                  ],
                ),
                content: Text(
                  'Your app is currently running in Paymob Simulation Mode.\n\n'
                  'Selected Method: ${_paymentMethod == 'card' ? 'Credit/Debit Card' : 'Mobile Wallet (${_walletNumberController.text})'}\n\n'
                  'This will simulate a successful payment in 2 seconds.',
                ),
              ),
            );
          }
          
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) Navigator.pop(context); // Close the sandbox dialog
          paymentSuccess = true;
        } else {
          // Live Paymob API Calls
          final email = patient.email;
          final phone = patient.phone.isNotEmpty ? patient.phone : '03001234567';
          // Split patient name for first/last name
          final nameParts = patient.name.split(' ');
          final firstName = nameParts.isNotEmpty ? nameParts[0] : 'Patient';
          final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : 'User';

          // 1. Get Auth Token
          final authToken = await _paymobService.getAuthToken();
          if (authToken == null) throw Exception("Failed to authenticate with Paymob");

          // 2. Create Order
          final orderId = await _paymobService.createOrder(
            authToken: authToken,
            amount: 500.0,
            currency: 'PKR',
          );
          if (orderId == null) throw Exception("Failed to register order with Paymob");

          String? checkoutUrl;

          if (_paymentMethod == 'card') {
            // 3. Get Payment Key for Card
            final paymentKey = await _paymobService.getPaymentKey(
              authToken: authToken,
              orderId: orderId,
              amount: 500.0,
              currency: 'PKR',
              integrationId: AppConstants.paymobCardIntegrationId,
              email: email,
              phone: phone,
              firstName: firstName,
              lastName: lastName,
            );
            if (paymentKey == null) throw Exception("Failed to generate payment key for Card");
            checkoutUrl = _paymobService.getCardIframeUrl(paymentKey);
          } else {
            // 3. Get Payment Key for Wallet
            final paymentKey = await _paymobService.getPaymentKey(
              authToken: authToken,
              orderId: orderId,
              amount: 500.0,
              currency: 'PKR',
              integrationId: AppConstants.paymobWalletIntegrationId,
              email: email,
              phone: phone,
              firstName: firstName,
              lastName: lastName,
            );
            if (paymentKey == null) throw Exception("Failed to generate payment key for Wallet");

            // 4. Request Wallet Redirection Url
            checkoutUrl = await _paymobService.getWalletRedirectionUrl(
              paymentKey: paymentKey,
              walletNumber: _walletNumberController.text.trim(),
            );
            if (checkoutUrl == null) throw Exception("Failed to retrieve Mobile Wallet redirection URL");
          }

          // 5. Present WebView Checkout Screen
          final String finalUrl = checkoutUrl;
          if (mounted) {
            final result = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (context) => PaymobCheckoutScreen(checkoutUrl: finalUrl),
              ),
            );
            paymentSuccess = result ?? false;
          }
        }
      }

      if (paymentSuccess) {
        // Confirm booking in Firestore
        final bookingId = widget.appointment.appointmentId;
        final paymentTxId = isSubscribed
            ? 'SUB_BYPASS_MOCK_123'
            : _paymentMethod == 'qr'
                ? 'EP_TID_${_tidController.text.trim()}'
                : 'PAYMOB_TX_${_paymentMethod.toUpperCase()}_${DateTime.now().millisecondsSinceEpoch}';

        await ref.read(appointmentBookingControllerProvider.notifier).confirmPaymentSuccess(
              bookingId,
              paymentTxId,
            );

        if (!mounted) return;

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Booking Confirmed'),
              ],
            ),
            content: Text(
              isSubscribed
                  ? 'Your appointment has been successfully booked using your corporate subscription.'
                  : _paymentMethod == 'qr'
                      ? 'Your payment Transaction ID (TID) has been submitted. The doctor will verify and confirm your appointment.'
                      : 'Payment processed successfully. Your appointment is now confirmed.',
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const MyAppointmentsScreen()),
                    (route) => route.isFirst,
                  );
                },
                child: const Text('View Appointments', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment cancelled or failed. Please try again.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error completing transaction: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appt = widget.appointment;
    final patient = ref.watch(authProvider).value;
    final isSubscribed = patient?.isSubscriptionActive ?? false;

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      appBar: AppBar(
        title: const Text('Checkout Payment'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Consultation Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 16),

                // Detail Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppConstants.cardColorDark : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildSummaryRow('Doctor Name', 'Dr. ${appt.doctorName}'),
                      const SizedBox(height: 10),
                      _buildSummaryRow('Specialty', appt.doctorSpecialty),
                      const SizedBox(height: 10),
                      _buildSummaryRow('Schedule', DateFormat('dd MMM yyyy, hh:mm a').format(appt.dateTime)),
                      const SizedBox(height: 10),
                      _buildSummaryRow('Consultation', appt.consultationType.toUpperCase()),
                      const Divider(height: 24),
                      _buildSummaryRow(
                        'Consultation Fee',
                        'PKR 500', // Mock/Standard fee
                        isBold: true,
                        color: AppConstants.primaryColor,
                      ),
                    ],
                  ),
                ),

                // Payment Method Selection
                if (!isSubscribed) ...[
                  const SizedBox(height: 28),
                  const Text(
                    'Select Payment Method',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      // Card Option
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _paymentMethod = 'card'),
                          child: _buildPaymentOptionCard(
                            icon: Icons.credit_card,
                            label: 'Card',
                            isSelected: _paymentMethod == 'card',
                            isDark: isDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Wallet Option
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _paymentMethod = 'wallet'),
                          child: _buildPaymentOptionCard(
                            icon: Icons.account_balance_wallet,
                            label: 'Wallet API',
                            isSelected: _paymentMethod == 'wallet',
                            isDark: isDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // QR Option
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _paymentMethod = 'qr'),
                          child: _buildPaymentOptionCard(
                            icon: Icons.qr_code_scanner,
                            label: 'EasyPaisa QR',
                            isSelected: _paymentMethod == 'qr',
                            isDark: isDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_paymentMethod == 'wallet') ...[
                    const SizedBox(height: 20),
                    Form(
                      key: _formKey,
                      child: TextFormField(
                        controller: _walletNumberController,
                        keyboardType: TextInputType.phone,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        decoration: InputDecoration(
                          labelText: 'Mobile Wallet Account Number',
                          labelStyle: TextStyle(color: isDark ? Colors.grey : Colors.black54),
                          hintText: 'e.g., 03001234567',
                          hintStyle: const TextStyle(color: Colors.grey),
                          prefixIcon: const Icon(Icons.phone_android, color: AppConstants.primaryColor),
                          filled: true,
                          fillColor: isDark ? AppConstants.cardColorDark : Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: AppConstants.primaryColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your wallet phone number';
                          }
                          if (value.trim().length < 10) {
                            return 'Please enter a valid Pakistani phone number';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                  if (_paymentMethod == 'qr') ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppConstants.cardColorDark : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Scan QR Code to Pay Direct',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 12),
                          // Display QR code image
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/easypaisa_qr.png',
                              height: 180,
                              width: 180,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Merchant details
                          _buildMerchantDetailRow('Account Title', 'BookDoctor Online', isDark),
                          _buildMerchantDetailRow('Mobile Number', '03456789012', isDark),
                          const Divider(height: 20),
                          const Text(
                            'Instructions:\n'
                            '1. Scan code or send fee (PKR 500) to the number above.\n'
                            '2. Copy the 11-digit Transaction ID (TID) from the success message.\n'
                            '3. Enter it below to submit verification request.',
                            style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Form(
                      key: _formKey,
                      child: TextFormField(
                        controller: _tidController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        decoration: InputDecoration(
                          labelText: 'EasyPaisa Transaction ID (TID)',
                          labelStyle: TextStyle(color: isDark ? Colors.grey : Colors.black54),
                          hintText: 'Enter 11-digit TID (e.g. 12345678901)',
                          hintStyle: const TextStyle(color: Colors.grey),
                          prefixIcon: const Icon(Icons.receipt_long, color: AppConstants.primaryColor),
                          filled: true,
                          fillColor: isDark ? AppConstants.cardColorDark : Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: AppConstants.primaryColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter the Transaction ID (TID)';
                          }
                          final cleanVal = value.trim();
                          if (cleanVal.length != 11 || double.tryParse(cleanVal) == null) {
                            return 'Please enter a valid 11-digit Transaction ID';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ],

                const SizedBox(height: 32),

                // Corporate subscription warning/info banner or Security Banner
                if (isSubscribed)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppConstants.secondaryColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppConstants.secondaryColor),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.workspace_premium, color: AppConstants.secondaryColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Corporate Benefit Active',
                                style: TextStyle(fontWeight: FontWeight.bold, color: AppConstants.secondaryColor, fontSize: 13),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Your subscription covers this booking. No payment is required.',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.lock_outline, color: AppConstants.primaryColor),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Payment processed securely via Paymob. You can use credit/debit cards or local mobile wallets (EasyPaisa/JazzCash).',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 40),

                // Submit trigger
                CustomButton(
                  text: isSubscribed ? 'Confirm Booking (Subscription Covered)' : 'Pay & Confirm Appointment',
                  color: isSubscribed ? AppConstants.secondaryColor : AppConstants.primaryColor,
                  isLoading: _isLoading,
                  onPressed: _handlePayment,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isBold = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            fontSize: isBold ? 16 : 14,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentOptionCard({
    required IconData icon,
    required String label,
    required bool isSelected,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: isSelected
            ? AppConstants.primaryColor.withOpacity(0.1)
            : (isDark ? AppConstants.cardColorDark : Colors.white),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSelected
              ? AppConstants.primaryColor
              : (isDark ? Colors.grey.shade800 : Colors.grey.shade300),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? AppConstants.primaryColor : Colors.grey,
            size: 24,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected
                  ? AppConstants.primaryColor
                  : (isDark ? Colors.grey.shade300 : Colors.black87),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMerchantDetailRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
