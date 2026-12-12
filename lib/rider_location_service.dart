
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class RiderLocationService {
  static StreamSubscription<Position>? _positionSubscription;

  static Future<void> startTracking({
    required String riderId,
    required String orderId,
  }) async {
    final serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('Please turn on GPS location.');
    }

    LocationPermission permission =
    await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is not granted.');
    }

    await stopTracking();

    // Get the current GPS position immediately.
    final currentPosition = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );

    await _saveLocation(
      riderId,
      orderId,
      currentPosition,
    );

    // Continue receiving live GPS updates.
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 0,
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
          (Position position) async {
        await _saveLocation(
          riderId,
          orderId,
          position,
        );
      },
      onError: (error) {
        print('GPS tracking error: $error');
      },
    );
  }

  static Future<void> _saveLocation(
      String riderId,
      String orderId,
      Position position,
      ) async {
    try {
      await FirebaseFirestore.instance
          .collection('riderLocations')
          .doc(riderId)
          .set({
        'riderId': riderId,
        'orderId': orderId,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'trackingActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print(
        'GPS UPDATED: ${position.latitude}, ${position.longitude}',
      );
    } catch (e) {
      print('GPS Firestore update error: $e');
    }
  }

  static Future<void> stopTracking() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
  }
}
