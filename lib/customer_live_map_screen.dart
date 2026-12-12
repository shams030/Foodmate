
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class CustomerLiveMapScreen extends StatelessWidget {
  final String riderId;

  const CustomerLiveMapScreen({
    super.key,
    required this.riderId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Your Rider'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('riderLocations')
            .doc(riderId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load rider location.'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('Rider location is not available yet.'),
            );
          }

          final data = snapshot.data!.data();

          if (data == null ||
              data['latitude'] == null ||
              data['longitude'] == null) {
            return const Center(
              child: Text('Waiting for rider GPS location...'),
            );
          }

          final latitude =
          (data['latitude'] as num).toDouble();

          final longitude =
          (data['longitude'] as num).toDouble();

          final riderLocation = LatLng(
            latitude,
            longitude,
          );

          final trackingActive =
              data['trackingActive'] == true;

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                color: trackingActive
                    ? Colors.green.shade50
                    : Colors.orange.shade50,
                child: Text(
                  trackingActive
                      ? 'Rider location is updating live'
                      : 'Rider tracking has stopped',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: trackingActive
                        ? Colors.green.shade800
                        : Colors.orange.shade900,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: riderLocation,
                    initialZoom: 15,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName:
                      'com.esoft.foodmate',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: riderLocation,
                          width: 60,
                          height: 60,
                          child: const Icon(
                            Icons.delivery_dining,
                            color: Colors.deepOrange,
                            size: 45,
                          ),
                        ),
                      ],
                    ),
                    RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution(
                          'OpenStreetMap contributors',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
