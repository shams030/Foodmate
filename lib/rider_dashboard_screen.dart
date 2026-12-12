
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'rider_location_service.dart';

class RiderDashboardScreen extends StatefulWidget {
  const RiderDashboardScreen({super.key});

  @override
  State<RiderDashboardScreen> createState() =>
      _RiderDashboardScreenState();
}

class _RiderDashboardScreenState
    extends State<RiderDashboardScreen> {

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      resumeGpsTracking();
    });
  }

  // Automatically resume GPS tracking when Rider Dashboard opens.
  Future<void> resumeGpsTracking() async {
    final rider = FirebaseAuth.instance.currentUser;

    if (rider == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('orders')
          .where('riderId', isEqualTo: rider.uid)
          .get();

      for (final doc in snapshot.docs) {
        final order = doc.data();
        final status = order['orderStatus'] ?? 'Placed';

        if (status == 'Out for Delivery') {
          await RiderLocationService.startTracking(
            riderId: rider.uid,
            orderId: doc.id,
          );

          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('GPS tracking resumed successfully!'),
              backgroundColor: Colors.green,
            ),
          );

          // One active delivery per rider.
          break;
        }
      }
    } catch (e) {
      debugPrint('Unable to resume GPS tracking: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('GPS tracking error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> updateOrderStatus(
      BuildContext context,
      String orderId,
      String status,
      ) async {
    final rider = FirebaseAuth.instance.currentUser;

    if (rider == null) return;

    try {
      // Start GPS tracking when delivery begins.
      if (status == 'Out for Delivery') {
        await RiderLocationService.startTracking(
          riderId: rider.uid,
          orderId: orderId,
        );
      }

      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({
        'orderStatus': status,
      });

      // Stop GPS tracking when delivery is completed.
      if (status == 'Delivered') {
        await RiderLocationService.stopTracking();

        await FirebaseFirestore.instance
            .collection('riderLocations')
            .doc(rider.uid)
            .set({
          'riderId': rider.uid,
          'orderId': orderId,
          'trackingActive': false,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'Out for Delivery'
                ? 'GPS tracking started!'
                : status == 'Delivered'
                ? 'Delivery completed. GPS tracking stopped.'
                : 'Order status updated to $status',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (status == 'Out for Delivery') {
        await RiderLocationService.stopTracking();
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update order: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rider = FirebaseAuth.instance.currentUser;

    if (rider == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login again.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F2),
      appBar: AppBar(
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        title: const Text('Rider Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await RiderLocationService.stopTracking();
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.deepOrange,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, Rider!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Manage your assigned deliveries here.',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'My Assigned Orders',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .where('riderId', isEqualTo: rider.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load orders.'),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final orders = snapshot.data?.docs ?? [];

                if (orders.isEmpty) {
                  return const Center(
                    child: Text('No orders assigned yet.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index].data()
                    as Map<String, dynamic>;

                    final orderId = orders[index].id;

                    final customerName =
                        order['customerName'] ?? 'Customer';

                    final phone =
                        order['customerPhone'] ??
                            order['phone'] ??
                            order['deliveryPhone'] ??
                            'Not available';

                    final address =
                        order['deliveryAddress'] ??
                            order['address'] ??
                            'Address not available';

                    final deliveryDate =
                        order['deliveryDate'] ?? 'Not available';

                    final deliveryTime =
                        order['deliveryTimeSlot'] ??
                            order['timeSlot'] ??
                            'Not available';

                    final status =
                        order['orderStatus'] ?? 'Placed';

                    final total =
                        order['totalAmount'] ??
                            order['total'] ??
                            order['grandTotal'] ??
                            0;

                    final items =
                        order['items'] as List? ?? [];

                    final nextStatuses = <String, String>{
                      'Placed': 'Preparing',
                      'Confirmed': 'Preparing',
                      'Preparing': 'Out for Delivery',
                      'Out for Delivery': 'Delivered',
                    };

                    final nextStatus = nextStatuses[status];

                    return Card(
                      color: Colors.white,
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order: $orderId',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const Divider(height: 24),
                            const Text(
                              'Customer Details',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _detailRow(
                              Icons.person,
                              'Customer',
                              customerName.toString(),
                            ),
                            _detailRow(
                              Icons.phone,
                              'Phone',
                              phone.toString(),
                            ),
                            _detailRow(
                              Icons.location_on,
                              'Address',
                              address.toString(),
                            ),
                            _detailRow(
                              Icons.calendar_today,
                              'Delivery Date',
                              deliveryDate.toString(),
                            ),
                            _detailRow(
                              Icons.access_time,
                              'Time Slot',
                              deliveryTime.toString(),
                            ),
                            const Divider(height: 24),
                            const Text(
                              'Ordered Items',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (items.isEmpty)
                              const Text(
                                'No item details available.',
                              ),
                            ...items.map((item) {
                              if (item is! Map) {
                                return const SizedBox.shrink();
                              }

                              final name =
                                  item['name'] ?? 'Food Item';

                              final quantity =
                                  item['quantity'] ?? 1;

                              final price =
                                  item['total'] ??
                                      item['price'] ??
                                      0;

                              return Padding(
                                padding:
                                const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '$name x $quantity',
                                      ),
                                    ),
                                    Text(
                                      'LKR $price',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const Divider(height: 24),
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Amount',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  'LKR $total',
                                  style: const TextStyle(
                                    color: Colors.deepOrange,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius:
                                BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Order Status: $status',
                                style: const TextStyle(
                                  color: Colors.deepOrange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (status == 'Out for Delivery') ...[
                              const SizedBox(height: 10),
                              const Row(
                                children: [
                                  Icon(
                                    Icons.gps_fixed,
                                    color: Colors.green,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'GPS tracking active',
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (nextStatus != null) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    updateOrderStatus(
                                      context,
                                      orderId,
                                      nextStatus,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.local_shipping,
                                  ),
                                  label: Text(
                                    nextStatus == 'Delivered'
                                        ? 'Confirm Delivery'
                                        : 'Update to $nextStatus',
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                    Colors.deepOrange,
                                    foregroundColor: Colors.white,
                                    padding:
                                    const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ] else if (status == 'Delivered') ...[
                              const SizedBox(height: 12),
                              const Center(
                                child: Text(
                                  'Delivery Completed!',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ] else if (status == 'Cancelled') ...[
                              const SizedBox(height: 12),
                              const Center(
                                child: Text(
                                  'This order has been cancelled.',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 19,
            color: Colors.deepOrange,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '$label: $value',
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
