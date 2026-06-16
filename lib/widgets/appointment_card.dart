import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../constants/app_constants.dart';
import '../models/appointment_model.dart';
import '../providers/admin_provider.dart';

class AppointmentCard extends ConsumerStatefulWidget {
  final AppointmentModel appointment;
  final bool isDoctorRole;
  final bool isSubscriptionActive;
  final VoidCallback onStartCall;
  final VoidCallback? onCancel;
  final VoidCallback? onDownloadPrescription;
  final VoidCallback? onPay;

  const AppointmentCard({
    super.key,
    required this.appointment,
    required this.isDoctorRole,
    required this.isSubscriptionActive,
    required this.onStartCall,
    this.onCancel,
    this.onDownloadPrescription,
    this.onPay,
  });

  @override
  ConsumerState<AppointmentCard> createState() => _AppointmentCardState();
}

class _AppointmentCardState extends ConsumerState<AppointmentCard> {
  Timer? _timer;
  Duration _timeUntilStart = Duration.zero;
  bool _canStartCall = false;

  @override
  void initState() {
    super.initState();
    _updateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateTime();
    });
  }

  void _updateTime() {
    if (!mounted) return;
    final settings = ref.read(adminPlatformSettingsProvider).value;
    final allowCallAtAnyTime = settings?.allowCallAtAnyTime ?? false;
    final deactivateCallOption = settings?.deactivateCallOption ?? false;

    final now = DateTime.now();
    final appointmentTime = widget.appointment.dateTime;

    // Start Call window: 5 mins before appointment slot, until 10 mins after slot end (slot is 30 mins)
    final startTimeMinLimit = appointmentTime.subtract(const Duration(minutes: 5));
    final endTimeMaxLimit = appointmentTime.add(const Duration(minutes: 40)); // 30 mins slot + 10 mins threshold

    bool inWindow = now.isAfter(startTimeMinLimit) && now.isBefore(endTimeMaxLimit);
    if (allowCallAtAnyTime) {
      inWindow = true;
    }

    setState(() {
      _timeUntilStart = appointmentTime.difference(now);
      final callDeactivated = deactivateCallOption && !widget.isDoctorRole;
      _canStartCall = inWindow && !callDeactivated && widget.appointment.status != 'completed' && widget.appointment.status != 'cancelled';
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatCountdown() {
    if (_timeUntilStart.isNegative) {
      return "In Session / Passed";
    }
    if (_timeUntilStart.inDays > 0) {
      return "Starts in ${_timeUntilStart.inDays}d ${_timeUntilStart.inHours % 24}h";
    }
    final minutes = _timeUntilStart.inMinutes;
    final seconds = _timeUntilStart.inSeconds % 60;
    if (minutes > 0) {
      return "Starts in ${minutes}m ${seconds}s";
    }
    return "Starts in ${seconds}s";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appt = widget.appointment;

    // Check if paid or subscription active (critical rule!)
    final isPaymentValid = appt.paymentStatus == 'paid' || widget.isSubscriptionActive;

    Color statusColor;
    switch (appt.status) {
      case 'paid':
        statusColor = Colors.green;
        break;
      case 'pending_payment':
        statusColor = AppConstants.secondaryColor;
        break;
      case 'completed':
        statusColor = AppConstants.primaryColor;
        break;
      case 'cancelled':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      ),
      color: isDark ? AppConstants.cardColorDark : AppConstants.cardColorLight,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row (Status & Date)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    appt.status.toUpperCase().replaceAll('_', ' '),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
                Text(
                  DateFormat('dd MMM yyyy, hh:mm a').format(appt.dateTime),
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // Middle Info block
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                  radius: 24,
                  child: Icon(
                    widget.isDoctorRole ? Icons.person : Icons.medical_services,
                    color: AppConstants.primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isDoctorRole ? 'Patient: ${appt.patientName}' : 'Dr. ${appt.doctorName}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (!widget.isDoctorRole)
                        Text(
                          appt.doctorSpecialty,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                ),
                // Mode Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        appt.consultationType == 'video' ? Icons.videocam : Icons.chat,
                        size: 14,
                        color: AppConstants.primaryColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        appt.consultationType.toUpperCase(),
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppConstants.primaryColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Reason: "${appt.reasonForVisit}"',
              style: TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),

            // Live Countdown Timer for Upcoming Appointment
            if (appt.status == 'paid' && _timeUntilStart.isNegative == false)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Row(
                  children: [
                    const Icon(Icons.timer, color: AppConstants.secondaryColor, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      _formatCountdown(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),

            // Action Buttons
            Row(
              children: [
                // Prescription Download
                if (appt.status == 'completed' && appt.prescriptionUrl != null)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.download, size: 16),
                        label: const TextStyle(fontSize: 12).apply(color: AppConstants.primaryColor) is Text
                            ? const Text('Prescription')
                            : const Text('Prescription', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppConstants.primaryColor),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: widget.onDownloadPrescription,
                      ),
                    ),
                  ),

                // Pay Now button (only for patient when unpaid)
                if (!widget.isDoctorRole && appt.status == 'pending_payment')
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppConstants.secondaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: widget.onPay,
                        child: const Text('Pay Now', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),

                // Start Call (doctor/patient)
                if (appt.status != 'completed' && appt.status != 'cancelled')
                  Builder(
                    builder: (context) {
                      final settings = ref.watch(adminPlatformSettingsProvider).value;
                      final isDeactivated = (settings?.deactivateCallOption ?? false) && !widget.isDoctorRole;

                      return Expanded(
                        child: ElevatedButton.icon(
                          icon: Icon(Icons.videocam, size: 16, color: isDeactivated ? Colors.white70 : Colors.white),
                          label: Text(
                            isDeactivated ? 'Call Deactivated' : 'Start Call',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isDeactivated ? Colors.white70 : Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDeactivated
                                ? Colors.red.withOpacity(0.4)
                                : (_canStartCall && isPaymentValid ? AppConstants.primaryColor : Colors.grey),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () {
                            if (isDeactivated) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Calling option has been deactivated by admin.')),
                              );
                              return;
                            }
                            if (!isPaymentValid) {
                              // Tap triggers payment dialog check (critical business logic!)
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Payment Required'),
                                  content: const Text('Please complete payment first. Your appointment is pending payment.'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Close'),
                                    ),
                                    if (widget.onPay != null)
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: AppConstants.secondaryColor),
                                        onPressed: () {
                                          Navigator.pop(context);
                                          widget.onPay!();
                                        },
                                        child: const Text('Pay Now', style: TextStyle(color: Colors.white)),
                                      ),
                                  ],
                                ),
                              );
                            } else if (!_canStartCall) {
                              // Call outside time limits
                              final fmtTime = DateFormat('hh:mm a').format(appt.dateTime);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Call can only be started 5 mins before slot ($fmtTime) up to 10 mins after slot.')),
                              );
                            } else {
                              widget.onStartCall();
                            }
                          },
                        ),
                      );
                    },
                  ),

                // Cancel Button (appears if slot is in future)
                if (widget.onCancel != null && appt.status != 'completed' && appt.status != 'cancelled' && _timeUntilStart.isNegative == false) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                    onPressed: widget.onCancel,
                    tooltip: 'Cancel Appointment',
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
