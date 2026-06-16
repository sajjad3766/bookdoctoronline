import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../constants/app_constants.dart';
import '../../models/appointment_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/appointment_provider.dart';
import '../../widgets/appointment_card.dart';
import 'payment_screen.dart';
import 'video_consultation_screen.dart';

class MyAppointmentsScreen extends ConsumerWidget {
  const MyAppointmentsScreen({super.key});

  Future<void> _handleDownloadPrescription(BuildContext context, AppointmentModel appt) async {
    try {
      // Create PDF Document dynamically
      final pdf = pw.Document();
      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Header(level: 0, child: pw.Text("BookDoctor Online")),
                pw.SizedBox(height: 20),
                pw.Text("DIGITAL PRESCRIPTION", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18)),
                pw.Divider(),
                pw.SizedBox(height: 10),
                pw.Text("Doctor: Dr. ${appt.doctorName} (${appt.doctorSpecialty})"),
                pw.Text("Patient: ${appt.patientName}"),
                pw.Text("Date: ${appt.dateTime.toIso8601String().substring(0, 10)}"),
                pw.SizedBox(height: 30),
                pw.Text("Rx Recommendations:", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                pw.SizedBox(height: 10),
                pw.Text(appt.prescriptionUrl ?? "Rest and standard fluid intake."),
                pw.SizedBox(height: 40),
                pw.Divider(),
                pw.Text("Note: This is an automatically generated electronic prescription document."),
              ],
            );
          },
        ),
      );

      // Save PDF to local directory
      final output = await getApplicationDocumentsDirectory();
      final file = File("${output.path}/prescription_${appt.appointmentId.substring(0, 5)}.pdf");
      await file.writeAsBytes(await pdf.save());

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Prescription saved to Documents: ${file.path.split('/').last}'),
            action: SnackBarAction(label: 'OK', onPressed: () {}),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate PDF: $e')),
        );
      }
    }
  }

  void _confirmCancel(BuildContext context, WidgetRef ref, AppointmentModel appt) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Appointment?'),
        content: const Text(
          'If you cancel 2+ hours before the scheduled time, you will receive a full refund. Otherwise, no refund is issued.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              
              await ref.read(appointmentBookingControllerProvider.notifier).cancelAppointment(
                    appt.appointmentId,
                    appt.dateTime,
                  );

              final bookingResult = ref.read(appointmentBookingControllerProvider).value;
              
              if (context.mounted) {
                String msg = "Appointment cancelled.";
                if (bookingResult == 'cancelled_with_refund') {
                  msg = "Appointment cancelled. A full refund has been credited to your payment method.";
                } else if (bookingResult == 'cancelled_without_refund') {
                  msg = "Appointment cancelled. No refund issued as cancellation is within 2 hours of slot.";
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(msg)),
                );
              }
            },
            child: const Text('Cancel Appointment', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final patient = ref.watch(authProvider).value;
    final appointmentsState = ref.watch(patientAppointmentsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: isDark ? AppConstants.backgroundColorDark : AppConstants.backgroundColorLight,
        appBar: AppBar(
          title: const Text('My Appointments'),
          bottom: TabBar(
            indicatorColor: AppConstants.primaryColor,
            labelColor: AppConstants.primaryColor,
            unselectedLabelColor: isDark ? Colors.white70 : Colors.black54,
            tabs: const [
              Tab(text: 'Upcoming Slots'),
              Tab(text: 'Past Consultations'),
            ],
          ),
        ),
        body: SafeArea(
          child: appointmentsState.when(
            data: (appointments) {
              final now = DateTime.now();

              // Separate upcoming vs past/completed/cancelled
              final upcoming = appointments.where((appt) {
                final inFuture = appt.dateTime.isAfter(now.subtract(const Duration(minutes: 40)));
                return inFuture && appt.status != 'completed' && appt.status != 'cancelled';
              }).toList();

              final past = appointments.where((appt) {
                final passed = appt.dateTime.isBefore(now.subtract(const Duration(minutes: 40)));
                return passed || appt.status == 'completed' || appt.status == 'cancelled';
              }).toList();

              return TabBarView(
                children: [
                  // Tab 1: Upcoming slots
                  _buildAppointmentsList(
                    context, 
                    ref, 
                    upcoming, 
                    patient?.isSubscriptionActive ?? false, 
                    isUpcoming: true,
                  ),

                  // Tab 2: Past/history slots
                  _buildAppointmentsList(
                    context, 
                    ref, 
                    past, 
                    patient?.isSubscriptionActive ?? false, 
                    isUpcoming: false,
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppConstants.primaryColor)),
            error: (err, stack) => Center(child: Text('Error loading appointments: $err')),
          ),
        ),
      ),
    );
  }

  Widget _buildAppointmentsList(
    BuildContext context, 
    WidgetRef ref, 
    List<AppointmentModel> list, 
    bool isSubActive, 
    {required bool isUpcoming}
  ) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_note, size: 64, color: Colors.grey.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(isUpcoming ? 'No upcoming appointments scheduled.' : 'No past consultation history.'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final appt = list[index];
        return AppointmentCard(
          appointment: appt,
          isDoctorRole: false,
          isSubscriptionActive: isSubActive,
          onStartCall: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => VideoConsultationScreen(
                  appointment: appt,
                  isDoctorRole: false,
                ),
              ),
            );
          },
          onCancel: isUpcoming ? () => _confirmCancel(context, ref, appt) : null,
          onDownloadPrescription: appt.status == 'completed' && appt.prescriptionUrl != null
              ? () => _handleDownloadPrescription(context, appt)
              : null,
          onPay: appt.status == 'pending_payment'
              ? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => PaymentScreen(appointment: appt)),
                  );
                }
              : null,
        );
      },
    );
  }
}
