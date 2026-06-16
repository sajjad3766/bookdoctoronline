import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../models/doctor_model.dart';
import '../models/appointment_model.dart';
import '../models/payout_model.dart';
import '../models/support_ticket_model.dart';
import '../models/platform_settings_model.dart';
import '../models/notification_log_model.dart';
import 'auth_provider.dart';

// Patients List Provider
final adminPatientsProvider = FutureProvider.autoDispose<List<UserModel>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getPatients();
});

// Doctors List Provider
final adminDoctorsProvider = FutureProvider.autoDispose<List<DoctorModel>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getAllDoctorsAdmin();
});

// All Appointments Provider
final adminAppointmentsProvider = FutureProvider.autoDispose<List<AppointmentModel>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getAllAppointmentsAdmin();
});

// Payouts Provider
final adminPayoutsProvider = FutureProvider.autoDispose<List<PayoutModel>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getPayouts();
});

// Support Tickets Provider
final adminSupportTicketsProvider = FutureProvider.autoDispose<List<SupportTicketModel>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getSupportTickets();
});

// Platform Settings Provider
final adminPlatformSettingsProvider = FutureProvider.autoDispose<PlatformSettingsModel>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getPlatformSettings();
});

// Notification Logs Provider
final adminNotificationsLogProvider = FutureProvider.autoDispose<List<NotificationLogModel>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getNotificationLogs();
});

// Specialties Provider
final adminSpecialtiesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getSpecialties();
});

// Cities Provider
final adminCitiesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getCities();
});

// FAQs Provider
final adminFAQsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getFAQs();
});

// Promo Codes Provider
final adminPromoCodesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getPromoCodes();
});
