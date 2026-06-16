import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentModel {
  final String appointmentId;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialty;
  final DateTime dateTime;
  final String status; // 'pending_payment' | 'paid' | 'completed' | 'cancelled' | 'missed'
  final String paymentId;
  final String paymentStatus; // 'unpaid' | 'paid' | 'refunded'
  final String consultationType; // 'video' | 'audio' | 'chat'
  final String? prescriptionUrl;
  final String meetingLinkOrChannel;
  final String reasonForVisit;

  AppointmentModel({
    required this.appointmentId,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialty,
    required this.dateTime,
    required this.status,
    required this.paymentId,
    required this.paymentStatus,
    required this.consultationType,
    this.prescriptionUrl,
    required this.meetingLinkOrChannel,
    required this.reasonForVisit,
  });

  Map<String, dynamic> toMap() {
    return {
      'appointment_id': appointmentId,
      'patient_id': patientId,
      'patient_name': patientName,
      'doctor_id': doctorId,
      'doctor_name': doctorName,
      'doctor_specialty': doctorSpecialty,
      'date_time': Timestamp.fromDate(dateTime),
      'status': status,
      'payment_id': paymentId,
      'payment_status': paymentStatus,
      'consultation_type': consultationType,
      'prescription_url': prescriptionUrl,
      'meeting_link_or_channel': meetingLinkOrChannel,
      'reason_for_visit': reasonForVisit,
    };
  }

  factory AppointmentModel.fromMap(Map<String, dynamic> map) {
    DateTime parsedDateTime;
    var dt = map['date_time'];
    if (dt is Timestamp) {
      parsedDateTime = dt.toDate();
    } else if (dt is String) {
      parsedDateTime = DateTime.parse(dt);
    } else {
      parsedDateTime = DateTime.now();
    }

    return AppointmentModel(
      appointmentId: map['appointment_id'] ?? '',
      patientId: map['patient_id'] ?? '',
      patientName: map['patient_name'] ?? '',
      doctorId: map['doctor_id'] ?? '',
      doctorName: map['doctor_name'] ?? '',
      doctorSpecialty: map['doctor_specialty'] ?? '',
      dateTime: parsedDateTime,
      status: map['status'] ?? 'pending_payment',
      paymentId: map['payment_id'] ?? '',
      paymentStatus: map['payment_status'] ?? 'unpaid',
      consultationType: map['consultation_type'] ?? 'video',
      prescriptionUrl: map['prescription_url'],
      meetingLinkOrChannel: map['meeting_link_or_channel'] ?? '',
      reasonForVisit: map['reason_for_visit'] ?? '',
    );
  }

  AppointmentModel copyWith({
    String? appointmentId,
    String? patientId,
    String? patientName,
    String? doctorId,
    String? doctorName,
    String? doctorSpecialty,
    DateTime? dateTime,
    String? status,
    String? paymentId,
    String? paymentStatus,
    String? consultationType,
    String? prescriptionUrl,
    String? meetingLinkOrChannel,
    String? reasonForVisit,
  }) {
    return AppointmentModel(
      appointmentId: appointmentId ?? this.appointmentId,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      doctorSpecialty: doctorSpecialty ?? this.doctorSpecialty,
      dateTime: dateTime ?? this.dateTime,
      status: status ?? this.status,
      paymentId: paymentId ?? this.paymentId,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      consultationType: consultationType ?? this.consultationType,
      prescriptionUrl: prescriptionUrl ?? this.prescriptionUrl,
      meetingLinkOrChannel: meetingLinkOrChannel ?? this.meetingLinkOrChannel,
      reasonForVisit: reasonForVisit ?? this.reasonForVisit,
    );
  }
}
