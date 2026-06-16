import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/doctor_model.dart';
import '../models/appointment_model.dart';
import '../services/firestore_service.dart';
import 'auth_provider.dart';
import 'call_provider.dart';

// Doctor Filter State Providers
final doctorSearchQueryProvider = StateProvider<String>((ref) => "");
final specialtyFilterProvider = StateProvider<String>((ref) => "All");
final genderFilterProvider = StateProvider<String>((ref) => "All");
final minFeeFilterProvider = StateProvider<double>((ref) => 0.0);
final maxFeeFilterProvider = StateProvider<double>((ref) => 5000.0);
final minRatingFilterProvider = StateProvider<double>((ref) => 0.0);
final availableTodayFilterProvider = StateProvider<bool>((ref) => false);

// Filtered Doctor List Future Provider
final filteredDoctorsProvider = FutureProvider<List<DoctorModel>>((ref) async {
  final firestore = ref.watch(firestoreServiceProvider);
  final searchQuery = ref.watch(doctorSearchQueryProvider).toLowerCase();
  final specialty = ref.watch(specialtyFilterProvider);
  final gender = ref.watch(genderFilterProvider);
  final minFee = ref.watch(minFeeFilterProvider);
  final maxFee = ref.watch(maxFeeFilterProvider);
  final minRating = ref.watch(minRatingFilterProvider);
  final availableToday = ref.watch(availableTodayFilterProvider);

  // Fetch from database with filters
  List<DoctorModel> doctors = await firestore.getDoctors(
    specialty: specialty,
    gender: gender,
    minFee: minFee,
    maxFee: maxFee,
    minRating: minRating,
    availableToday: availableToday,
  );

  // Apply search query filter locally on names
  if (searchQuery.isNotEmpty) {
    doctors = doctors.where((doc) => doc.name.toLowerCase().contains(searchQuery)).toList();
  }

  return doctors;
});

// Stream Providers for Live Appointments Lists
final patientAppointmentsProvider = StreamProvider<List<AppointmentModel>>((ref) {
  final authState = ref.watch(authProvider);
  final firestore = ref.watch(firestoreServiceProvider);
  final user = authState.value;

  if (user == null) return Stream.value([]);
  return firestore.getAppointmentsForPatient(user.uid);
});

final doctorAppointmentsProvider = StreamProvider<List<AppointmentModel>>((ref) {
  final authState = ref.watch(authProvider);
  final firestore = ref.watch(firestoreServiceProvider);
  final user = authState.value;

  if (user == null) return Stream.value([]);
  return firestore.getAppointmentsForDoctor(user.uid);
});

// Booking State Controller
final appointmentBookingControllerProvider = StateNotifierProvider<AppointmentBookingNotifier, AsyncValue<String?>>((ref) {
  return AppointmentBookingNotifier(
    firestoreService: ref.watch(firestoreServiceProvider),
    ref: ref,
  );
});

class AppointmentBookingNotifier extends StateNotifier<AsyncValue<String?>> {
  final FirestoreService _firestoreService;
  final Ref _ref;

  AppointmentBookingNotifier({
    required FirestoreService firestoreService,
    required Ref ref,
  })  : _firestoreService = firestoreService,
        _ref = ref,
        super(const AsyncValue.data(null));

  Future<AppointmentModel?> createPendingAppointment({
    required DoctorModel doctor,
    required DateTime slot,
    required String reason,
    required String type,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = _ref.read(authProvider).value;
      if (user == null) throw Exception("User must be logged in to book appointment.");

      final apptId = const Uuid().v4();
      final channelName = 'room_${apptId.substring(0, 8)}';

      final appointment = AppointmentModel(
        appointmentId: apptId,
        patientId: user.uid,
        patientName: user.name,
        doctorId: doctor.doctorId,
        doctorName: doctor.name,
        doctorSpecialty: doctor.specialty,
        dateTime: slot,
        status: 'pending_payment',
        paymentId: '',
        paymentStatus: 'unpaid',
        consultationType: type,
        meetingLinkOrChannel: channelName,
        reasonForVisit: reason,
      );

      await _firestoreService.createAppointment(appointment);
      state = AsyncValue.data(apptId);
      return appointment;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> confirmPaymentSuccess(String appointmentId, String paymentId) async {
    state = const AsyncValue.loading();
    try {
      await _firestoreService.updateAppointmentStatus(
        appointmentId,
        'paid',
        'paid',
        paymentId: paymentId,
      );
      state = const AsyncValue.data('payment_confirmed');
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> cancelAppointment(String appointmentId, DateTime appointmentTime) async {
    state = const AsyncValue.loading();
    try {
      // Calculate cancellation timing refund logic (2+ hours before)
      final now = DateTime.now();
      final hoursDifference = appointmentTime.difference(now).inHours;
      final shouldRefund = hoursDifference >= 2;

      await _firestoreService.cancelAppointment(appointmentId, refund: shouldRefund);
      state = AsyncValue.data(shouldRefund ? 'cancelled_with_refund' : 'cancelled_without_refund');
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> submitPrescription(String appointmentId, String prescriptionDetails) async {
    state = const AsyncValue.loading();
    try {
      // Complete appointment by attaching prescription
      await _firestoreService.uploadPrescriptionUrl(appointmentId, prescriptionDetails);
      state = const AsyncValue.data('prescription_submitted');
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }
}
