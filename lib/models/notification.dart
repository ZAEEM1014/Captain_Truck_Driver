import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String customerId;
  final String tripId;
  final String title;
  final String message;
  final String type;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.customerId,
    required this.tripId,
    required this.title,
    required this.message,
    required this.type,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.isRead,
  });

  factory NotificationModel.fromMap(Map<String, dynamic> map, String id) {
    return NotificationModel(
      id: id,
      customerId: map['customerId'] ?? '',
      tripId: map['tripId'] ?? '',
      title: map['title'] ?? '',
      message: map['message'] ?? '',
      type: map['type'] ?? '',
      status: map['status'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: map['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'customerId': customerId,
      'tripId': tripId,
      'title': title,
      'message': message,
      'type': type,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isRead': isRead,
    };
  }
}
