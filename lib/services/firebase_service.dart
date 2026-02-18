import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart';
import '../models/user_model.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Users collection
  CollectionReference get _usersCollection => _firestore.collection('users');

  // Orders collection
  CollectionReference get _ordersCollection => _firestore.collection('orders');

  // Save user
  Future<void> saveUser(UserModel user) async {
    await _usersCollection.doc(user.id).set(user.toMap());
  }

  // Get user
  Future<UserModel?> getUser(String userId) async {
    final doc = await _usersCollection.doc(userId).get();
    if (doc.exists) {
      return UserModel.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  // Get all staff members
  Future<List<UserModel>> getAllStaff() async {
    final snapshot = await _usersCollection
        .where('role', isEqualTo: 'staff')
        .get();
    return snapshot.docs.map((doc) {
      return UserModel.fromMap(doc.data() as Map<String, dynamic>);
    }).toList();
  }

  // Stream of staff members
  Stream<List<UserModel>> getStaffStream() {
    return _usersCollection
        .where('role', isEqualTo: 'staff')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  // Create order
  Future<void> createOrder(OrderModel order) async {
    await _ordersCollection.doc(order.id).set(order.toMap());
  }

  // Update order status
  Future<void> updateOrderStatus(String orderId, String status) async {
    await _ordersCollection.doc(orderId).update({'status': status});
  }

  // Get pending orders stream for specific staff (includes global + targeted orders)
  Stream<List<OrderModel>> getPendingOrdersForStaff(String staffId) {
    return _ordersCollection
        .where('status', isEqualTo: 'pending')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data() as Map<String, dynamic>))
          .where((order) => order.targetStaffId == null || order.targetStaffId == staffId)
          .toList();
    });
  }

  // Get user orders stream (for employee) - pending first, then recent
  Stream<List<OrderModel>> getUserOrdersStream(String userId) {
    return _ordersCollection
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) {
      final orders = snapshot.docs.map((doc) {
        return OrderModel.fromMap(doc.data() as Map<String, dynamic>);
      }).toList();

      // Sort: pending first, then by timestamp descending
      orders.sort((a, b) {
        if (a.status == 'pending' && b.status != 'pending') return -1;
        if (a.status != 'pending' && b.status == 'pending') return 1;
        return b.timestamp.compareTo(a.timestamp);
      });

      return orders;
    });
  }

  // Get all orders for today for specific staff - pending first, then recent
  Stream<List<OrderModel>> getTodayOrdersForStaff(String staffId) {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);

    return _ordersCollection
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      final orders = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data() as Map<String, dynamic>))
          .where((order) => order.targetStaffId == null || order.targetStaffId == staffId)
          .toList();

      // Sort: pending first, then by timestamp descending
      orders.sort((a, b) {
        if (a.status == 'pending' && b.status != 'pending') return -1;
        if (a.status != 'pending' && b.status == 'pending') return 1;
        return b.timestamp.compareTo(a.timestamp);
      });

      return orders;
    });
  }
}
