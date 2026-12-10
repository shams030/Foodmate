
import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String userId;
  final String customerName;
  final String phoneNumber;
  final String deliveryAddress;
  final String deliveryDate;
  final String timeSlot;
  final List<Map<String, dynamic>> items;
  final double totalAmount;
  final String orderStatus;
  final DateTime createdAt;

  OrderModel({
    required this.userId,
    required this.customerName,
    required this.phoneNumber,
    required this.deliveryAddress,
    required this.deliveryDate,
    required this.timeSlot,
    required this.items,
    required this.totalAmount,
    this.orderStatus = 'Placed',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'customerName': customerName,
      'phoneNumber': phoneNumber,
      'deliveryAddress': deliveryAddress,
      'deliveryDate': deliveryDate,
      'timeSlot': timeSlot,
      'items': items,
      'totalAmount': totalAmount,
      'orderStatus': orderStatus,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    return OrderModel(
      userId: map['userId'] ?? '',
      customerName: map['customerName'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      deliveryAddress: map['deliveryAddress'] ?? '',
      deliveryDate: map['deliveryDate'] ?? '',
      timeSlot: map['timeSlot'] ?? '',
      items: List<Map<String, dynamic>>.from(
        (map['items'] ?? []).map(
              (item) => Map<String, dynamic>.from(item),
        ),
      ),
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      orderStatus: map['orderStatus'] ?? 'Placed',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
