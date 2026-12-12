
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'customer_live_map_screen.dart';

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  static const Color primaryColor = Color(0xFFFF5722);

  static const List<String> orderStatuses = [
    'Placed',
    'Confirmed',
    'Preparing',
    'Out for Delivery',
    'Delivered',
  ];

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login to view your orders.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F2),
      appBar: AppBar(
        title: const Text(
          'My Orders',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load orders.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            );
          }

          final orders = snapshot.data?.docs ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long,
                    size: 70,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No orders yet!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text('Your orders will appear here.'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final document = orders[index];
              final order = document.data();

              final items =
                  (order['items'] as List<dynamic>?) ?? [];

              final total =
                  (order['totalAmount'] as num?)?.toDouble() ?? 0;

              final status =
                  order['orderStatus']?.toString() ?? 'Placed';

              final riderId =
                  order['riderId']?.toString() ?? '';

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Order Details',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              borderRadius:
                              BorderRadius.circular(20),
                            ),
                            child: Text(
                              status,
                              style: const TextStyle(
                                color: Colors.deepOrange,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Divider(height: 24),

                      _detailRow(
                        'Customer',
                        order['customerName']?.toString() ?? '',
                      ),
                      _detailRow(
                        'Phone',
                        order['phoneNumber']?.toString() ?? '',
                      ),
                      _detailRow(
                        'Address',
                        order['deliveryAddress']?.toString() ?? '',
                      ),
                      _detailRow(
                        'Delivery Date',
                        order['deliveryDate']?.toString() ?? '',
                      ),
                      _detailRow(
                        'Time Slot',
                        order['timeSlot']?.toString() ?? '',
                      ),

                      const Divider(height: 24),

                      const Text(
                        'Order Tracking',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 16),

                      _buildOrderProgress(status),

                      if (status == 'Out for Delivery' &&
                          riderId.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      CustomerLiveMapScreen(
                                        riderId: riderId,
                                      ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.location_on),
                            label: const Text('Track Rider Live'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                      ],

                      if (status == 'Out for Delivery' &&
                          riderId.isEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Rider has not been assigned yet.',
                          style: TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],

                      const Divider(height: 24),

                      const Text(
                        'Ordered Items',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      ...items.map((item) {
                        final itemMap =
                        Map<String, dynamic>.from(item as Map);

                        final name = itemMap['name'] ??
                            itemMap['productName'] ??
                            'Food';

                        final quantity = itemMap['quantity'] ?? 1;

                        final itemTotal = (itemMap['total'] ??
                            itemMap['subtotal'] ??
                            0) as num;

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 5,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('$name x $quantity'),
                              ),
                              Text(
                                'LKR ${itemTotal.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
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
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'LKR ${total.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 18,
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  static Widget _buildOrderProgress(String status) {
    final currentIndex = orderStatuses.indexOf(status);

    if (status == 'Cancelled') {
      return const Row(
        children: [
          Icon(
            Icons.cancel,
            color: Colors.red,
            size: 25,
          ),
          SizedBox(width: 10),
          Text(
            'This order has been cancelled.',
            style: TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );
    }

    if (currentIndex == -1) {
      return Text(
        'Current status: $status',
        style: const TextStyle(
          color: primaryColor,
          fontWeight: FontWeight.bold,
        ),
      );
    }

    return Column(
      children: List.generate(orderStatuses.length, (index) {
        final isCompleted = index <= currentIndex;
        final isLast = index == orderStatuses.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Icon(
                  isCompleted
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: isCompleted
                      ? primaryColor
                      : Colors.grey.shade400,
                  size: 23,
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 30,
                    color: index < currentIndex
                        ? primaryColor
                        : Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                orderStatuses[index],
                style: TextStyle(
                  fontWeight: index == currentIndex
                      ? FontWeight.bold
                      : FontWeight.normal,
                  color: isCompleted
                      ? primaryColor
                      : Colors.grey,
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  static Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
