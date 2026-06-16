import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../models/doctor_model.dart';
import '../../providers/appointment_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import 'payment_screen.dart';

class BookingFlowScreen extends ConsumerStatefulWidget {
  final DoctorModel doctor;
  final String selectedSlotIso;

  const BookingFlowScreen({
    super.key,
    required this.doctor,
    required this.selectedSlotIso,
  });

  @override
  ConsumerState<BookingFlowScreen> createState() => _BookingFlowScreenState();
}

class _BookingFlowScreenState extends ConsumerState<BookingFlowScreen> {
  final _reasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _consultationType = 'video'; // 'video' | 'audio' | 'chat'

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleProceedToPayment() async {
    if (!_formKey.currentState!.validate()) return;

    final bookingController = ref.read(appointmentBookingControllerProvider.notifier);

    try {
      final slotDateTime = DateTime.parse(widget.selectedSlotIso);

      // 1. Create the pending appointment record in Firestore
      final pendingAppt = await bookingController.createPendingAppointment(
        doctor: widget.doctor,
        slot: slotDateTime,
        reason: _reasonController.text.trim(),
        type: _consultationType,
      );

      if (!mounted) return;

      if (pendingAppt != null) {
        // 2. Route directly to Payment Checkout Screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentScreen(appointment: pendingAppt),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to initialize booking: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final doc = widget.doctor;
    final slotTime = DateTime.parse(widget.selectedSlotIso);
    final bookingState = ref.watch(appointmentBookingControllerProvider);

    return Scaffold(
      backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
      appBar: AppBar(
        title: const Text('Confirm Details'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Doctor info summary widget
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  color: isDark ? AppConstants.cardColorDark : Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundImage: NetworkImage(
                            doc.profilePic.isNotEmpty 
                                ? doc.profilePic 
                                : 'https://images.unsplash.com/photo-1622253692010-333f2da6031d?auto=format&fit=crop&q=80&w=200',
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doc.name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${doc.specialty} • ${doc.qualification}',
                                style: const TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Selected Time slot details widget
                const Text('Selected Schedule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  color: AppConstants.primaryColor.withOpacity(0.08),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month, color: AppConstants.primaryColor),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat('dd MMMM yyyy (EEEE)').format(slotTime),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        const Spacer(),
                        const Icon(Icons.access_time, color: AppConstants.primaryColor),
                        const SizedBox(width: 6),
                        Text(
                          DateFormat('hh:mm a').format(slotTime),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 40),

                // Consultation Mode Selector radio options
                const Text('Consultation Mode', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildModeCard('video', 'Video Call', Icons.videocam),
                    const SizedBox(width: 12),
                    _buildModeCard('audio', 'Audio Call', Icons.phone),
                    const SizedBox(width: 12),
                    _buildModeCard('chat', 'Text Chat', Icons.chat),
                  ],
                ),
                const Divider(height: 40),

                // Reason for visit text area
                const Text('Reason for Visit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _reasonController,
                  maxLines: 4,
                  maxLength: 250,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'Describe your symptoms, queries, or medical history...',
                    hintStyle: const TextStyle(color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                      borderSide: BorderSide(color: isDark ? Colors.grey[700]! : Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                      borderSide: const BorderSide(color: AppConstants.primaryColor, width: 2),
                    ),
                    filled: true,
                    fillColor: isDark ? AppConstants.cardColorDark : Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please briefly describe the reason for your appointment.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                CustomButton(
                  text: 'Proceed to Payment',
                  color: AppConstants.primaryColor,
                  isLoading: bookingState.isLoading,
                  onPressed: _handleProceedToPayment,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeCard(String type, String title, IconData icon) {
    final isSelected = _consultationType == type;
    final color = isSelected ? AppConstants.primaryColor : Colors.grey;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _consultationType = type),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? AppConstants.primaryColor.withOpacity(0.08) : Colors.transparent,
            border: Border.all(color: color, width: isSelected ? 2 : 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
