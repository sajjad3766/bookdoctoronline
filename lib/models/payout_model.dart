import 'package:cloud_firestore/cloud_firestore.dart';

class PayoutModel {
  final String payoutId;
  final String doctorId;
  final String doctorName;
  final double amount;
  final String status; // 'pending' | 'processed' | 'failed'
  final String paymentMethod; // 'bank_transfer' | 'jazzcash' | 'easypaisa'
  final Map<String, dynamic> accountDetails;
  final DateTime? processedAt;
  final String? processedBy;

  PayoutModel({
    required this.payoutId,
    required this.doctorId,
    required this.doctorName,
    required this.amount,
    required this.status,
    required this.paymentMethod,
    required this.accountDetails,
    this.processedAt,
    this.processedBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'payout_id': payoutId,
      'doctor_id': doctorId,
      'doctor_name': doctorName,
      'amount': amount,
      'status': status,
      'payment_method': paymentMethod,
      'account_details': accountDetails,
      'processed_at': processedAt != null ? Timestamp.fromDate(processedAt!) : null,
      'processed_by': processedBy,
    };
  }

  factory PayoutModel.fromMap(Map<String, dynamic> map) {
    DateTime? parsedProcessedAt;
    var dt = map['processed_at'];
    if (dt is Timestamp) {
      parsedProcessedAt = dt.toDate();
    } else if (dt is String) {
      parsedProcessedAt = DateTime.tryParse(dt);
    }

    return PayoutModel(
      payoutId: map['payout_id'] ?? '',
      doctorId: map['doctor_id'] ?? '',
      doctorName: map['doctor_name'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] ?? 'pending',
      paymentMethod: map['payment_method'] ?? 'bank_transfer',
      accountDetails: Map<String, dynamic>.from(map['account_details'] ?? {}),
      processedAt: parsedProcessedAt,
      processedBy: map['processed_by'],
    );
  }

  PayoutModel copyWith({
    String? payoutId,
    String? doctorId,
    String? doctorName,
    double? amount,
    String? status,
    String? paymentMethod,
    Map<String, dynamic>? accountDetails,
    DateTime? processedAt,
    String? processedBy,
  }) {
    return PayoutModel(
      payoutId: payoutId ?? this.payoutId,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      accountDetails: accountDetails ?? this.accountDetails,
      processedAt: processedAt ?? this.processedAt,
      processedBy: processedBy ?? this.processedBy,
    );
  }
}
