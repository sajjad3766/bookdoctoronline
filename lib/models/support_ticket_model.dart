import 'package:cloud_firestore/cloud_firestore.dart';

class TicketMessage {
  final String senderId;
  final String senderName;
  final String message;
  final DateTime timestamp;

  TicketMessage({
    required this.senderId,
    required this.senderName,
    required this.message,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'sender_id': senderId,
      'sender_name': senderName,
      'message': message,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory TicketMessage.fromMap(Map<String, dynamic> map) {
    DateTime parsedTimestamp;
    var dt = map['timestamp'];
    if (dt is Timestamp) {
      parsedTimestamp = dt.toDate();
    } else if (dt is String) {
      parsedTimestamp = DateTime.parse(dt);
    } else {
      parsedTimestamp = DateTime.now();
    }

    return TicketMessage(
      senderId: map['sender_id'] ?? '',
      senderName: map['sender_name'] ?? '',
      message: map['message'] ?? '',
      timestamp: parsedTimestamp,
    );
  }
}

class SupportTicketModel {
  final String ticketId;
  final String userId;
  final String userName;
  final String userRole; // 'patient' | 'doctor'
  final String subject;
  final String category; // 'payment' | 'technical' | 'other'
  final String priority; // 'high' | 'medium' | 'low'
  final String status; // 'open' | 'in_progress' | 'resolved' | 'closed'
  final List<TicketMessage> messages;
  final DateTime? resolvedAt;
  final String? resolutionNote;

  SupportTicketModel({
    required this.ticketId,
    required this.userId,
    required this.userName,
    required this.userRole,
    required this.subject,
    required this.category,
    required this.priority,
    required this.status,
    required this.messages,
    this.resolvedAt,
    this.resolutionNote,
  });

  Map<String, dynamic> toMap() {
    return {
      'ticket_id': ticketId,
      'user_id': userId,
      'user_name': userName,
      'user_role': userRole,
      'subject': subject,
      'category': category,
      'priority': priority,
      'status': status,
      'messages': messages.map((m) => m.toMap()).toList(),
      'resolved_at': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
      'resolution_note': resolutionNote,
    };
  }

  factory SupportTicketModel.fromMap(Map<String, dynamic> map) {
    DateTime? parsedResolvedAt;
    var dt = map['resolved_at'];
    if (dt is Timestamp) {
      parsedResolvedAt = dt.toDate();
    } else if (dt is String) {
      parsedResolvedAt = DateTime.tryParse(dt);
    }

    var msgsData = map['messages'] as List?;
    List<TicketMessage> parsedMessages = [];
    if (msgsData != null) {
      parsedMessages = msgsData
          .map((m) => TicketMessage.fromMap(Map<String, dynamic>.from(m)))
          .toList();
    }

    return SupportTicketModel(
      ticketId: map['ticket_id'] ?? '',
      userId: map['user_id'] ?? '',
      userName: map['user_name'] ?? '',
      userRole: map['user_role'] ?? 'patient',
      subject: map['subject'] ?? '',
      category: map['category'] ?? 'other',
      priority: map['priority'] ?? 'low',
      status: map['status'] ?? 'open',
      messages: parsedMessages,
      resolvedAt: parsedResolvedAt,
      resolutionNote: map['resolution_note'],
    );
  }

  SupportTicketModel copyWith({
    String? ticketId,
    String? userId,
    String? userName,
    String? userRole,
    String? subject,
    String? category,
    String? priority,
    String? status,
    List<TicketMessage>? messages,
    DateTime? resolvedAt,
    String? resolutionNote,
  }) {
    return SupportTicketModel(
      ticketId: ticketId ?? this.ticketId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userRole: userRole ?? this.userRole,
      subject: subject ?? this.subject,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      messages: messages ?? this.messages,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolutionNote: resolutionNote ?? this.resolutionNote,
    );
  }
}
