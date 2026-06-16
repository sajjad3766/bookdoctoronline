import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/doctor_model.dart';
import '../models/appointment_model.dart';
import '../models/admin_model.dart';
import '../models/payout_model.dart';
import '../models/support_ticket_model.dart';
import '../models/platform_settings_model.dart';
import '../models/notification_log_model.dart';
import 'firebase_service.dart';

class FirestoreService {
  FirebaseFirestore get _db => FirebaseService.firestore;

  // --- User Profile Operations ---
  Future<void> saveUserProfile(UserModel user) async {
    try {
      await _db.collection('users').doc(user.uid).set(user.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving user profile: $e");
      rethrow;
    }
  }

  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get().timeout(const Duration(seconds: 4));
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching user profile: $e");
      rethrow;
    }
  }

  // --- Doctor Operations ---
  Future<void> saveDoctorProfile(DoctorModel doctor) async {
    try {
      await _db.collection('doctors').doc(doctor.doctorId).set(doctor.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving doctor profile: $e");
      rethrow;
    }
  }

  Future<DoctorModel?> getDoctorProfile(String doctorId) async {
    try {
      final doc = await _db.collection('doctors').doc(doctorId).get();
      if (doc.exists && doc.data() != null) {
        return DoctorModel.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching doctor profile: $e");
      rethrow;
    }
  }

  // Multi-Filter Search Doctors Query
  Future<List<DoctorModel>> getDoctors({
    String? specialty,
    String? gender,
    double? minFee,
    double? maxFee,
    double? minRating,
    bool? availableToday,
  }) async {
    try {
      Query query = _db.collection('doctors');

      if (specialty != null && specialty.isNotEmpty && specialty != 'All') {
        query = query.where('specialty', isEqualTo: specialty);
      }
      if (gender != null && gender.isNotEmpty && gender != 'All') {
        query = query.where('gender', isEqualTo: gender);
      }
      if (minRating != null && minRating > 0) {
        query = query.where('rating', isGreaterThanOrEqualTo: minRating);
      }

      final snapshot = await query.get();
      List<DoctorModel> doctors = snapshot.docs
          .map((doc) => DoctorModel.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      // Perform local filtering for fee range and availability to avoid composite index requirements
      if (minFee != null) {
        doctors = doctors.where((doc) => doc.consultationFee >= minFee).toList();
      }
      if (maxFee != null) {
        doctors = doctors.where((doc) => doc.consultationFee <= maxFee).toList();
      }
      if (availableToday == true) {
        final todayStr = DateTime.now().toIso8601String().substring(0, 10);
        final now = DateTime.now();
        doctors = doctors.where((doc) {
          return doc.availableSlots.any((slot) {
            if (!slot.startsWith(todayStr)) return false;
            final slotDateTime = DateTime.tryParse(slot);
            if (slotDateTime == null) return false;
            return slotDateTime.isAfter(now);
          });
        }).toList();
      }

      return doctors;
    } catch (e) {
      debugPrint("Error listing doctors: $e");
      rethrow;
    }
  }

  // --- Appointment Operations ---
  Future<void> createAppointment(AppointmentModel appointment) async {
    try {
      // Create appointment record
      await _db.collection('appointments').doc(appointment.appointmentId).set(appointment.toMap());

      // Update doctor's slot list (remove selected slot)
      final docRef = _db.collection('doctors').doc(appointment.doctorId);
      final docSnap = await docRef.get();
      if (docSnap.exists) {
        final doctor = DoctorModel.fromMap(docSnap.data()!);
        final slotIso = appointment.dateTime.toIso8601String();
        final updatedSlots = List<String>.from(doctor.availableSlots)..remove(slotIso);
        await docRef.update({'available_slots': updatedSlots});
      }
    } catch (e) {
      debugPrint("Error creating appointment: $e");
      rethrow;
    }
  }

  Future<AppointmentModel?> getAppointment(String appointmentId) async {
    try {
      final doc = await _db.collection('appointments').doc(appointmentId).get();
      if (doc.exists && doc.data() != null) {
        return AppointmentModel.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching appointment: $e");
      rethrow;
    }
  }

  Future<void> updateAppointmentStatus(String appointmentId, String status, String paymentStatus, {String? paymentId}) async {
    try {
      final Map<String, dynamic> updates = {
        'status': status,
        'payment_status': paymentStatus,
      };
      if (paymentId != null) {
        updates['payment_id'] = paymentId;
      }
      await _db.collection('appointments').doc(appointmentId).update(updates);
    } catch (e) {
      debugPrint("Error updating appointment status: $e");
      rethrow;
    }
  }

  Stream<List<AppointmentModel>> getAppointmentsForPatient(String patientId) {
    return _db.collection('appointments')
        .where('patient_id', isEqualTo: patientId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => AppointmentModel.fromMap(doc.data()))
              .toList();
          list.sort((a, b) => b.dateTime.compareTo(a.dateTime));
          return list;
        });
  }

  Stream<List<AppointmentModel>> getAppointmentsForDoctor(String doctorId) {
    return _db.collection('appointments')
        .where('doctor_id', isEqualTo: doctorId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => AppointmentModel.fromMap(doc.data()))
              .toList();
          list.sort((a, b) => b.dateTime.compareTo(a.dateTime));
          return list;
        });
  }

  Future<void> cancelAppointment(String appointmentId, {bool refund = false}) async {
    try {
      final docRef = _db.collection('appointments').doc(appointmentId);
      final docSnap = await docRef.get();
      if (!docSnap.exists) return;

      final appointment = AppointmentModel.fromMap(docSnap.data()!);

      // Update status
      await docRef.update({
        'status': 'cancelled',
        'payment_status': refund ? 'refunded' : appointment.paymentStatus,
      });

      // Restore doctor availability slot
      final docRefDoctor = _db.collection('doctors').doc(appointment.doctorId);
      final docSnapDoctor = await docRefDoctor.get();
      if (docSnapDoctor.exists) {
        final doctor = DoctorModel.fromMap(docSnapDoctor.data()!);
        final slotIso = appointment.dateTime.toIso8601String();
        if (!doctor.availableSlots.contains(slotIso)) {
          final updatedSlots = List<String>.from(doctor.availableSlots)..add(slotIso);
          updatedSlots.sort();
          await docRefDoctor.update({'available_slots': updatedSlots});
        }
      }
    } catch (e) {
      debugPrint("Error cancelling appointment: $e");
      rethrow;
    }
  }

  // --- Review Submission ---
  Future<void> submitDoctorReview(String doctorId, double rating, String reviewText) async {
    try {
      // 1. Save review in a subcollection
      final reviewDoc = _db.collection('doctors').doc(doctorId).collection('reviews').doc();
      await reviewDoc.set({
        'rating': rating,
        'text': reviewText,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // 2. Re-calculate average rating for doctor
      final reviewsSnap = await _db.collection('doctors').doc(doctorId).collection('reviews').get();
      double totalRating = 0;
      int reviewsCount = reviewsSnap.docs.length;

      for (var doc in reviewsSnap.docs) {
        totalRating += (doc.data()['rating'] as num).toDouble();
      }

      double averageRating = reviewsCount > 0 ? (totalRating / reviewsCount) : 0.0;
      // Round to 1 decimal place
      averageRating = double.parse(averageRating.toStringAsFixed(1));

      await _db.collection('doctors').doc(doctorId).update({
        'rating': averageRating,
        'total_reviews': reviewsCount,
      });
    } catch (e) {
      debugPrint("Error submitting review: $e");
      rethrow;
    }
  }

  // --- Save prescription URL ---
  // --- Save prescription URL ---
  Future<void> uploadPrescriptionUrl(String appointmentId, String url) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'prescription_url': url,
        'status': 'completed',
      });
    } catch (e) {
      debugPrint("Error updating prescription URL: $e");
      rethrow;
    }
  }

  // --- Admin Operations ---
  Future<void> saveAdminProfile(AdminModel admin) async {
    try {
      await _db.collection('admins').doc(admin.uid).set(admin.toMap(), SetOptions(merge: true));
      // Also update the users collection to mark role as admin
      await _db.collection('users').doc(admin.uid).set({
        'uid': admin.uid,
        'name': admin.name,
        'email': admin.email,
        'role': 'admin',
        'status': 'active',
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving admin profile: $e");
      rethrow;
    }
  }

  Future<AdminModel?> getAdminProfile(String uid) async {
    try {
      final doc = await _db.collection('admins').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return AdminModel.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching admin profile: $e");
      rethrow;
    }
  }

  Future<List<AdminModel>> getAdmins() async {
    try {
      final snapshot = await _db.collection('admins').get();
      return snapshot.docs.map((doc) => AdminModel.fromMap(doc.data())).toList();
    } catch (e) {
      debugPrint("Error fetching admins: $e");
      rethrow;
    }
  }

  // --- Patient Admin Operations ---
  Future<List<UserModel>> getPatients() async {
    try {
      final snapshot = await _db.collection('users').where('role', isEqualTo: 'patient').get();
      return snapshot.docs.map((doc) => UserModel.fromMap(doc.data())).toList();
    } catch (e) {
      debugPrint("Error fetching patients list: $e");
      rethrow;
    }
  }

  Future<void> blockUnblockUser(String uid, String status) async {
    try {
      await _db.collection('users').doc(uid).update({'status': status});
    } catch (e) {
      debugPrint("Error blocking/unblocking user: $e");
      rethrow;
    }
  }

  Future<void> deleteUserAccount(String uid) async {
    try {
      await _db.collection('users').doc(uid).delete();
      await _db.collection('doctors').doc(uid).delete();
    } catch (e) {
      debugPrint("Error deleting user: $e");
      rethrow;
    }
  }

  // --- Doctor Admin Operations ---
  Future<List<DoctorModel>> getAllDoctorsAdmin() async {
    try {
      final snapshot = await _db.collection('doctors').get();
      return snapshot.docs.map((doc) => DoctorModel.fromMap(doc.data())).toList();
    } catch (e) {
      debugPrint("Error fetching doctors admin list: $e");
      rethrow;
    }
  }

  Future<void> updateDoctorProfileAdmin(DoctorModel doctor) async {
    try {
      await _db.collection('doctors').doc(doctor.doctorId).set(doctor.toMap(), SetOptions(merge: true));
      await _db.collection('users').doc(doctor.doctorId).update({'name': doctor.name});
    } catch (e) {
      debugPrint("Error updating doctor profile by admin: $e");
      rethrow;
    }
  }

  // --- Payout Operations ---
  Future<void> savePayout(PayoutModel payout) async {
    try {
      await _db.collection('payouts').doc(payout.payoutId).set(payout.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving payout: $e");
      rethrow;
    }
  }

  Future<List<PayoutModel>> getPayouts() async {
    try {
      final snapshot = await _db.collection('payouts').get();
      return snapshot.docs.map((doc) => PayoutModel.fromMap(doc.data())).toList();
    } catch (e) {
      debugPrint("Error fetching payouts: $e");
      rethrow;
    }
  }

  // --- Support Ticket Operations ---
  Future<void> saveSupportTicket(SupportTicketModel ticket) async {
    try {
      await _db.collection('support_tickets').doc(ticket.ticketId).set(ticket.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving support ticket: $e");
      rethrow;
    }
  }

  Future<List<SupportTicketModel>> getSupportTickets() async {
    try {
      final snapshot = await _db.collection('support_tickets').get();
      return snapshot.docs.map((doc) => SupportTicketModel.fromMap(doc.data())).toList();
    } catch (e) {
      debugPrint("Error fetching support tickets: $e");
      rethrow;
    }
  }

  Future<void> replyToTicket(String ticketId, TicketMessage message) async {
    try {
      await _db.collection('support_tickets').doc(ticketId).update({
        'messages': FieldValue.arrayUnion([message.toMap()]),
        'status': 'in_progress',
      });
    } catch (e) {
      debugPrint("Error replying to ticket: $e");
      rethrow;
    }
  }

  Future<void> updateTicketStatus(String ticketId, String status, {String? resolutionNote}) async {
    try {
      final updates = <String, dynamic>{'status': status};
      if (status == 'resolved' || status == 'closed') {
        updates['resolved_at'] = Timestamp.now();
        if (resolutionNote != null) {
          updates['resolution_note'] = resolutionNote;
        }
      }
      await _db.collection('support_tickets').doc(ticketId).update(updates);
    } catch (e) {
      debugPrint("Error updating ticket status: $e");
      rethrow;
    }
  }

  // --- Platform Settings Operations ---
  Future<void> savePlatformSettings(PlatformSettingsModel settings) async {
    try {
      await _db.collection('platform_settings').doc(settings.settingId).set(settings.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving platform settings: $e");
      rethrow;
    }
  }

  Future<PlatformSettingsModel> getPlatformSettings() async {
    try {
      final doc = await _db.collection('platform_settings').doc('platform_config').get();
      if (doc.exists && doc.data() != null) {
        return PlatformSettingsModel.fromMap(doc.data()!);
      }
      return PlatformSettingsModel(
        settingId: 'platform_config',
        commissionPercentage: 20,
        minWithdrawalAmount: 1000,
        cancellationHoursBefore: 2,
        maxCallDurationMinutes: 60,
        enableCallRecording: true,
        allowCallAtAnyTime: false,
        deactivateCallOption: false,
      );
    } catch (e) {
      debugPrint("Error fetching platform settings: $e");
      rethrow;
    }
  }

  // --- Notification Log Operations ---
  Future<void> saveNotificationLog(NotificationLogModel log) async {
    try {
      await _db.collection('notifications_log').doc(log.notificationId).set(log.toMap());
    } catch (e) {
      debugPrint("Error saving notification log: $e");
      rethrow;
    }
  }

  Future<List<NotificationLogModel>> getNotificationLogs() async {
    try {
      final snapshot = await _db.collection('notifications_log').get();
      final list = snapshot.docs.map((doc) => NotificationLogModel.fromMap(doc.data())).toList();
      list.sort((a, b) => b.sentAt.compareTo(a.sentAt));
      return list;
    } catch (e) {
      debugPrint("Error fetching notification logs: $e");
      rethrow;
    }
  }

  // --- Content Management (CRUD) ---
  // Specialties
  Future<List<Map<String, dynamic>>> getSpecialties() async {
    try {
      final snapshot = await _db.collection('specialties').orderBy('display_order').get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    } catch (e) {
      debugPrint("Error getting specialties: $e");
      return [];
    }
  }

  Future<void> saveSpecialty(String id, Map<String, dynamic> data) async {
    try {
      await _db.collection('specialties').doc(id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving specialty: $e");
      rethrow;
    }
  }

  Future<void> deleteSpecialty(String id) async {
    try {
      await _db.collection('specialties').doc(id).delete();
    } catch (e) {
      debugPrint("Error deleting specialty: $e");
      rethrow;
    }
  }

  // Cities
  Future<List<Map<String, dynamic>>> getCities() async {
    try {
      final snapshot = await _db.collection('cities').get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    } catch (e) {
      debugPrint("Error getting cities: $e");
      return [];
    }
  }

  Future<void> saveCity(String id, Map<String, dynamic> data) async {
    try {
      await _db.collection('cities').doc(id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving city: $e");
      rethrow;
    }
  }

  Future<void> deleteCity(String id) async {
    try {
      await _db.collection('cities').doc(id).delete();
    } catch (e) {
      debugPrint("Error deleting city: $e");
      rethrow;
    }
  }

  // FAQs
  Future<List<Map<String, dynamic>>> getFAQs() async {
    try {
      final snapshot = await _db.collection('faqs').get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    } catch (e) {
      debugPrint("Error getting faqs: $e");
      return [];
    }
  }

  Future<void> saveFAQ(String id, Map<String, dynamic> data) async {
    try {
      await _db.collection('faqs').doc(id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving faq: $e");
      rethrow;
    }
  }

  Future<void> deleteFAQ(String id) async {
    try {
      await _db.collection('faqs').doc(id).delete();
    } catch (e) {
      debugPrint("Error deleting faq: $e");
      rethrow;
    }
  }

  // Promo Codes
  Future<List<Map<String, dynamic>>> getPromoCodes() async {
    try {
      final snapshot = await _db.collection('promo_codes').get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    } catch (e) {
      debugPrint("Error getting promo codes: $e");
      return [];
    }
  }

  Future<void> savePromoCode(String id, Map<String, dynamic> data) async {
    try {
      await _db.collection('promo_codes').doc(id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error saving promo code: $e");
      rethrow;
    }
  }

  Future<void> deletePromoCode(String id) async {
    try {
      await _db.collection('promo_codes').doc(id).delete();
    } catch (e) {
      debugPrint("Error deleting promo code: $e");
      rethrow;
    }
  }

  // Platform Appointments Tracker
  Future<List<AppointmentModel>> getAllAppointmentsAdmin() async {
    try {
      final snapshot = await _db.collection('appointments').get();
      return snapshot.docs.map((doc) => AppointmentModel.fromMap(doc.data())).toList();
    } catch (e) {
      debugPrint("Error fetching all appointments by admin: $e");
      rethrow;
    }
  }
}
