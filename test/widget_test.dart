import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:bookdoctoronline/models/appointment_model.dart';
import 'package:bookdoctoronline/models/platform_settings_model.dart';
import 'package:bookdoctoronline/providers/admin_provider.dart';
import 'package:bookdoctoronline/widgets/appointment_card.dart';
import 'package:bookdoctoronline/screens/common/splash_screen.dart';
import 'package:bookdoctoronline/screens/patient/patient_home_screen.dart';
import 'package:bookdoctoronline/screens/doctor/doctor_dashboard_screen.dart';
import 'package:bookdoctoronline/providers/auth_provider.dart';
import 'package:bookdoctoronline/models/user_model.dart';
import 'package:bookdoctoronline/models/doctor_model.dart';
import 'package:bookdoctoronline/services/firestore_service.dart';

void main() {
  group('Doctor Appointment App Test Suite', () {
    
    testWidgets('1. Payment Before Call Logic - Block call if unpaid & unsubscribed', (WidgetTester tester) async {
      bool callTriggered = false;

      final appointment = AppointmentModel(
        appointmentId: 'test_appt_123',
        patientId: 'patient_001',
        patientName: 'Zain',
        doctorId: 'doc_001',
        doctorName: 'Khan',
        doctorSpecialty: 'Cardiologist',
        dateTime: DateTime.now(), // in active window
        status: 'pending_payment',
        paymentId: '',
        paymentStatus: 'unpaid',
        consultationType: 'video',
        meetingLinkOrChannel: 'channel_123',
        reasonForVisit: 'Heart checkup',
      );

      // Mount the AppointmentCard
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminPlatformSettingsProvider.overrideWith(
              (ref) => PlatformSettingsModel(
                settingId: 'platform_config',
                commissionPercentage: 20,
                minWithdrawalAmount: 1000,
                cancellationHoursBefore: 2,
                maxCallDurationMinutes: 60,
                enableCallRecording: true,
                allowCallAtAnyTime: false,
                deactivateCallOption: false,
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: AppointmentCard(
                appointment: appointment,
                isDoctorRole: false,
                isSubscriptionActive: false, // Inactive subscription
                onStartCall: () {
                  callTriggered = true;
                },
              ),
            ),
          ),
        ),
      );

      // Tap the Start Call button
      final buttonFinder = find.text('Start Call');
      expect(buttonFinder, findsOneWidget);
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      // Verify call trigger is FALSE (bypassed) and Alert Dialog appears
      expect(callTriggered, isFalse);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Please complete payment first. Your appointment is pending payment.'), findsOneWidget);
    });

    testWidgets('2. Payment Before Call Logic - Allow call if paid', (WidgetTester tester) async {
      bool callTriggered = false;

      final appointment = AppointmentModel(
        appointmentId: 'test_appt_123',
        patientId: 'patient_001',
        patientName: 'Zain',
        doctorId: 'doc_001',
        doctorName: 'Khan',
        doctorSpecialty: 'Cardiologist',
        dateTime: DateTime.now(), // in active window
        status: 'paid',
        paymentId: 'stripe_tx_123',
        paymentStatus: 'paid',
        consultationType: 'video',
        meetingLinkOrChannel: 'channel_123',
        reasonForVisit: 'Heart checkup',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminPlatformSettingsProvider.overrideWith(
              (ref) => PlatformSettingsModel(
                settingId: 'platform_config',
                commissionPercentage: 20,
                minWithdrawalAmount: 1000,
                cancellationHoursBefore: 2,
                maxCallDurationMinutes: 60,
                enableCallRecording: true,
                allowCallAtAnyTime: false,
                deactivateCallOption: false,
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: AppointmentCard(
                appointment: appointment,
                isDoctorRole: false,
                isSubscriptionActive: false,
                onStartCall: () {
                  callTriggered = true;
                },
              ),
            ),
          ),
        ),
      );

      // Tap Start Call button
      final buttonFinder = find.text('Start Call');
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      // Verify call trigger is TRUE, no Alert Dialog is displayed
      expect(callTriggered, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('3. Role-Based Redirection - Redirect to Doctor Dashboard if user is doctor', (WidgetTester tester) async {
      final mockDoctor = UserModel(
        uid: 'doc_999',
        role: 'doctor',
        name: 'Dr. Khan',
        email: 'doctor@test.com',
        phone: '+92300000000',
        profilePic: '',
        city: 'Lahore',
        age: 40,
        gender: 'Male',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreServiceProvider.overrideWithValue(FakeFirestoreService()),
            authProvider.overrideWith((ref) => AuthNotifierMock(mockDoctor)),
          ],
          child: const MaterialApp(
            home: SplashScreen(),
          ),
        ),
      );

      // Allow splash verification time to complete redirects
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      // Verify Doctor Dashboard screen is loaded
      expect(find.byType(DoctorDashboardScreen), findsOneWidget);
      expect(find.byType(PatientHomeScreen), findsNothing);
    });

    testWidgets('4. Role-Based Redirection - Redirect to Patient Dashboard if user is patient', (WidgetTester tester) async {
      final mockPatient = UserModel(
        uid: 'patient_777',
        role: 'patient',
        name: 'Zain Syed',
        email: 'patient@test.com',
        phone: '+92300000000',
        profilePic: '',
        city: 'Karachi',
        age: 26,
        gender: 'Male',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreServiceProvider.overrideWithValue(FakeFirestoreService()),
            authProvider.overrideWith((ref) => AuthNotifierMock(mockPatient)),
          ],
          child: const MaterialApp(
            home: SplashScreen(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      // Verify Patient Home screen is loaded
      expect(find.byType(PatientHomeScreen), findsOneWidget);
      expect(find.byType(DoctorDashboardScreen), findsNothing);
    });
  });
}

// Simple Mock AuthNotifier for Riverpod Overrides
class AuthNotifierMock extends AuthNotifier {
  AuthNotifierMock(UserModel user)
      : super(
          auth: FakeFirebaseAuth(),
          firestoreService: FakeFirestoreService(),
        ) {
    state = AsyncValue.data(user);
  }
}

// Stubs for AuthNotifier dependencies
class FakeFirebaseAuth implements FirebaseAuth {
  @override
  Stream<User?> authStateChanges() => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeFirestoreService extends FirestoreService {
  @override
  Future<UserModel?> getUserProfile(String uid) async => null;

  @override
  Future<List<DoctorModel>> getDoctors({
    String? specialty,
    String? gender,
    double? minFee,
    double? maxFee,
    double? minRating,
    bool? availableToday,
  }) async {
    return [];
  }

  @override
  Stream<List<AppointmentModel>> getAppointmentsForDoctor(String doctorId) {
    return Stream.value([]);
  }

  @override
  Stream<List<AppointmentModel>> getAppointmentsForPatient(String patientId) {
    return Stream.value([]);
  }
}
