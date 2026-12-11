
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState
    extends State<AdminDashboardScreen> {
  final TextEditingController _searchController =
  TextEditingController();

  String selectedStatus = 'All';

  static const List<String> statuses = [
    'All',
    'Placed',
    'Confirmed',
    'Preparing',
    'Out for Delivery',
    'Delivered',
    'Cancelled',
  ];

  static const List<String> orderStatuses = [
    'Placed',
    'Confirmed',
    'Preparing',
    'Out for Delivery',
    'Delivered',
    'Cancelled',
  ];

  final Color orange = const Color(0xFFFF5722);
  final Color background = const Color(0xFFFFF8F2);

  Future<void> updateOrderStatus(
      String orderId,
      String status,
      ) async {
    await FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .update({
      'orderStatus': status,
    });
  }

  Future<void> assignRider(
      String orderId,
      String riderId,
      String riderName,
      ) async {
    await FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .update({
      'riderId': riderId,
      'riderName': riderName,
    });
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
  }

  void showMessage(String message, {bool success = true}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget buildStatCard(
      String title,
      int count,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  count.toString(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildRiderAssignment(
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    final assignedRiderId =
    data['riderId']?.toString();

    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('riders')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Unable to load riders.',
            style: TextStyle(color: Colors.red),
          );
        }

        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: LinearProgressIndicator(),
          );
        }

        final riders = snapshot.data?.docs.where((rider) {
          return rider.data()['role'] == 'rider';
        }).toList() ??
            [];

        final availableRiderIds =
        riders.map((rider) => rider.id).toSet();

        final selectedRiderId =
        availableRiderIds.contains(assignedRiderId)
            ? assignedRiderId
            : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Assign Delivery Rider',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            if (riders.isEmpty)
              const Text(
                'No riders found. Check the riders collection.',
                style: TextStyle(color: Colors.red),
              )
            else
              DropdownButtonFormField<String>(
                value: selectedRiderId,
                isExpanded: true,
                decoration: const InputDecoration(
                  hintText: 'Select a rider',
                  prefixIcon: Icon(Icons.delivery_dining),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items: riders.map((rider) {
                  final riderData = rider.data();

                  final riderName =
                      riderData['name']?.toString() ??
                          riderData['displayName']?.toString() ??
                          riderData['fullName']?.toString() ??
                          riderData['email']?.toString() ??
                          rider.id;

                  return DropdownMenuItem<String>(
                    value: rider.id,
                    child: Text(
                      riderName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (newRiderId) async {
                  if (newRiderId == null) return;

                  final selectedRider = riders.firstWhere(
                        (rider) => rider.id == newRiderId,
                  );

                  final riderData = selectedRider.data();

                  final riderName =
                      riderData['name']?.toString() ??
                          riderData['displayName']?.toString() ??
                          riderData['fullName']?.toString() ??
                          riderData['email']?.toString() ??
                          selectedRider.id;

                  try {
                    await assignRider(
                      document.id,
                      selectedRider.id,
                      riderName,
                    );

                    showMessage(
                      'Rider $riderName assigned successfully!',
                    );
                  } catch (e) {
                    showMessage(
                      'Rider assignment failed: $e',
                      success: false,
                    );
                  }
                },
              ),

            const SizedBox(height: 8),

            Row(
              children: [
                const Icon(
                  Icons.person_pin_circle,
                  color: Colors.deepOrange,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    selectedRiderId == null
                        ? 'Current Rider: Not assigned'
                        : 'Current Rider: ${data['riderName'] ?? selectedRiderId}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget buildOrderCard(
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    final customerName =
        data['customerName']?.toString() ?? 'Unknown';
    final phone =
        data['phoneNumber']?.toString() ?? '';
    final address =
        data['deliveryAddress']?.toString() ?? '';
    final deliveryDate =
        data['deliveryDate']?.toString() ?? '';
    final timeSlot =
        data['timeSlot']?.toString() ?? '';

    final total =
        (data['totalAmount'] as num?)?.toDouble() ?? 0;

    final status =
        data['orderStatus']?.toString() ?? 'Placed';

    final List<dynamic> items =
        data['items'] as List<dynamic>? ?? [];

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Customer Order',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),

            const Divider(height: 25),

            Text('Customer: $customerName'),
            const SizedBox(height: 5),
            Text('Phone: $phone'),
            const SizedBox(height: 5),
            Text('Address: $address'),
            const SizedBox(height: 5),
            Text('Delivery Date: $deliveryDate'),
            const SizedBox(height: 5),
            Text('Time Slot: $timeSlot'),

            const SizedBox(height: 15),

            const Text(
              'Ordered Items',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 7),

            ...items.map((item) {
              final itemData =
              Map<String, dynamic>.from(item as Map);

              final name =
                  itemData['name']?.toString() ?? 'Item';
              final quantity =
                  itemData['quantity'] ?? 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text('$name x $quantity'),
              );
            }),

            const Divider(height: 25),

            Text(
              'Total: LKR ${total.toStringAsFixed(0)}',
              style: TextStyle(
                color: orange,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),

            const SizedBox(height: 18),

            buildRiderAssignment(document),

            const Divider(height: 25),

            const Text(
              'Update Order Status',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            DropdownButtonFormField<String>(
              value: orderStatuses.contains(status)
                  ? status
                  : 'Placed',
              isExpanded: true,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              items: orderStatuses.map((value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (newStatus) async {
                if (newStatus == null ||
                    newStatus == status) {
                  return;
                }

                try {
                  await updateOrderStatus(
                    document.id,
                    newStatus,
                  );

                  showMessage(
                    'Order updated to $newStatus',
                  );
                } catch (e) {
                  showMessage(
                    'Update failed: $e',
                    success: false,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Foodmate Admin Dashboard',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: logout,
          ),
        ],
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(
                color: orange,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Error loading orders:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final allOrders = snapshot.data?.docs ?? [];

          int countStatus(String status) {
            return allOrders.where((order) {
              return (order.data()['orderStatus'] ?? 'Placed') ==
                  status;
            }).length;
          }

          final searchText =
          _searchController.text.toLowerCase().trim();

          final filteredOrders = allOrders.where((order) {
            final data = order.data();

            final name =
            (data['customerName'] ?? '')
                .toString()
                .toLowerCase();

            final phone =
            (data['phoneNumber'] ?? '')
                .toString()
                .toLowerCase();

            final status =
            (data['orderStatus'] ?? 'Placed').toString();

            final matchesSearch =
                name.contains(searchText) ||
                    phone.contains(searchText);

            final matchesStatus =
                selectedStatus == 'All' ||
                    status == selectedStatus;

            return matchesSearch && matchesStatus;
          }).toList();

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  color: Colors.orange.shade100,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Welcome, Admin!',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Order Management Overview',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 15),

                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics:
                        const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.9,
                        children: [
                          buildStatCard(
                            'Total Orders',
                            allOrders.length,
                            Icons.shopping_bag,
                            Colors.deepOrange,
                          ),
                          buildStatCard(
                            'Placed',
                            countStatus('Placed'),
                            Icons.access_time,
                            Colors.orange,
                          ),
                          buildStatCard(
                            'Confirmed',
                            countStatus('Confirmed'),
                            Icons.check_circle,
                            Colors.blue,
                          ),
                          buildStatCard(
                            'Preparing',
                            countStatus('Preparing'),
                            Icons.restaurant,
                            Colors.purple,
                          ),
                          buildStatCard(
                            'Out for Delivery',
                            countStatus('Out for Delivery'),
                            Icons.delivery_dining,
                            Colors.teal,
                          ),
                          buildStatCard(
                            'Delivered',
                            countStatus('Delivered'),
                            Icons.done_all,
                            Colors.green,
                          ),
                          buildStatCard(
                            'Cancelled',
                            countStatus('Cancelled'),
                            Icons.cancel,
                            Colors.red,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    12, 15, 12, 5,
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText:
                          'Search customer name or phone...',
                          prefixIcon:
                          const Icon(Icons.search),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(12),
                          ),
                        ),
                        onChanged: (_) {
                          setState(() {});
                        },
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child:
                            DropdownButtonFormField<String>(
                              value: selectedStatus,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Filter by Status',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(),
                              ),
                              items: statuses.map((status) {
                                return DropdownMenuItem(
                                  value: status,
                                  child: Text(status),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    selectedStatus = value;
                                  });
                                }
                              },
                            ),
                          ),

                          const SizedBox(width: 10),

                          IconButton(
                            tooltip: 'Refresh Orders',
                            onPressed: () {
                              setState(() {});
                            },
                            icon: const Icon(
                              Icons.refresh,
                              color: Colors.deepOrange,
                              size: 30,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Showing ${filteredOrders.length} of ${allOrders.length} orders',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    12, 10, 12, 25,
                  ),
                  child: filteredOrders.isEmpty
                      ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(35),
                      child: Text(
                        'No orders found.',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  )
                      : Column(
                    children: filteredOrders.map((order) {
                      return buildOrderCard(order);
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
