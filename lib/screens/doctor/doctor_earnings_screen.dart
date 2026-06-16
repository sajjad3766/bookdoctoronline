import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../providers/appointment_provider.dart';
import '../../widgets/custom_button.dart';

class DoctorEarningsScreen extends ConsumerStatefulWidget {
  const DoctorEarningsScreen({super.key});

  @override
  ConsumerState<DoctorEarningsScreen> createState() => _DoctorEarningsScreenState();
}

class _DoctorEarningsScreenState extends ConsumerState<DoctorEarningsScreen> {
  bool _isWithdrawing = false;

  void _handleWithdraw(double amount) {
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No earnings available to withdraw.')),
      );
      return;
    }

    setState(() => _isWithdrawing = true);
    
    // Simulate payment transaction network request
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _isWithdrawing = false);
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: const [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Withdrawal Requested'),
              ],
            ),
            content: Text(
              'Your request to withdraw PKR ${amount.toInt()} has been submitted. Funds will transfer to your registered bank account within 2-3 business days.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              )
            ],
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appointmentsState = ref.watch(doctorAppointmentsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      appBar: AppBar(
        title: const Text('Earnings & Payouts'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: appointmentsState.when(
          data: (appointments) {
            // Calculate earnings
            final completedAppts = appointments.where((appt) => appt.status == 'completed').toList();
            final earningsAmount = completedAppts.length * 500.0; // PKR 500 per completed call

            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Payout Payout card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppConstants.secondaryColor, Colors.orange],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppConstants.secondaryColor.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        )
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TOTAL WALLET BALANCE',
                          style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'PKR ${earningsAmount.toInt()}',
                          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'From ${completedAppts.length} completed video consultations',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 20),
                        
                        CustomButton(
                          text: 'Request Bank Withdrawal',
                          textColor: AppConstants.secondaryColor,
                          color: Colors.white,
                          isLoading: _isWithdrawing,
                          onPressed: () => _handleWithdraw(earningsAmount),
                        )
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),
                  const Text('Transaction Receipts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),

                  // Transactions List
                  Expanded(
                    child: completedAppts.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.account_balance_wallet_outlined, size: 50, color: Colors.grey.withOpacity(0.5)),
                                const SizedBox(height: 12),
                                const Text('No recent transaction receipts.', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: completedAppts.length,
                            separatorBuilder: (context, index) => const Divider(),
                            itemBuilder: (context, index) {
                              final appt = completedAppts[index];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundColor: Colors.green.withOpacity(0.1),
                                  child: const Icon(Icons.arrow_downward, color: Colors.green, size: 18),
                                ),
                                title: Text(appt.patientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                subtitle: Text(DateFormat('dd MMM yyyy, hh:mm a').format(appt.dateTime), style: const TextStyle(fontSize: 11)),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: const [
                                    Text('+ PKR 500', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14)),
                                    SizedBox(height: 4),
                                    Text('PAID', style: TextStyle(color: Colors.grey, fontSize: 9, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppConstants.secondaryColor)),
          error: (err, s) => Center(child: Text('Error loading transactions: $err')),
        ),
      ),
    );
  }
}
