import 'package:cloud_firestore/cloud_firestore.dart';
import 'models/order_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> saveOrder(OrderModel order) async {
    await _firestore.collection('orders').add(order.toMap());
  }
}