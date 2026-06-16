import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationLogModel {
  final String notificationId;
  final String title;
  final String body;
  final String targetAudience; // 'all_patients' | 'all_doctors' | 'specific_user'
  final String? targetUserId;
  final DateTime sentAt;
  final String sentBy;

  NotificationLogModel({
    required this.notificationId,
    required this.title,
    required this.body,
    required this.targetAudience,
    this.targetUserId,
    required this.sentAt,
    required this.sentBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'notification_id': notificationId,
      'title': title,
      'body': body,
      'target_audience': targetAudience,
      'target_user_id': targetUserId,
      'sent_at': Timestamp.fromDate(sentAt),
      'sent_by': sentBy,
    };
  }

  factory NotificationLogModel.fromMap(Map<String, dynamic> map) {
    DateTime parsedSentAt;
    var dt = map['sent_at'];
    if (dt is Timestamp) {
      parsedSentAt = dt.toDate();
    } else if (dt is String) {
      parsedSentAt = DateTime.parse(dt);
    } else {
      parsedSentAt = DateTime.now();
    }

    return NotificationLogModel(
      notificationId: map['notification_id'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      targetAudience: map['target_audience'] ?? 'all_patients',
      targetUserId: map['target_user_id'],
      sentAt: parsedSentAt,
      sentBy: map['sent_by'] ?? '',
    );
  }
}
