import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String id;
  final String userId;
  final String userName;
  final String desk;
  final String item;
  final String? customMessage;
  final String status; // 'pending' or 'done'
  final DateTime timestamp;
  final String? targetStaffId; // null = global (all staff can see)
  final String? targetStaffName;

  OrderModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.desk,
    required this.item,
    this.customMessage,
    required this.status,
    required this.timestamp,
    this.targetStaffId,
    this.targetStaffName,
  });

  bool get isGlobal => targetStaffId == null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'desk': desk,
      'item': item,
      'customMessage': customMessage,
      'status': status,
      'timestamp': Timestamp.fromDate(timestamp),
      'targetStaffId': targetStaffId,
      'targetStaffName': targetStaffName,
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    return OrderModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      desk: map['desk'] ?? '',
      item: map['item'] ?? '',
      customMessage: map['customMessage'],
      status: map['status'] ?? 'pending',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      targetStaffId: map['targetStaffId'],
      targetStaffName: map['targetStaffName'],
    );
  }
}
