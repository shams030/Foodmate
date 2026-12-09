
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Foodmate is currently configured for Android only.',
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'Foodmate is currently configured for Android only.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAms8wcZ4ydp5H_WQqmKPFYwNAr_gq-Zpc',
    appId: '1:501966225796:android:72ace0205ce7a043d0ddd1',
    messagingSenderId: '501966225796',
    projectId: 'foodmate-3d1a2',
    storageBucket: 'foodmate-3d1a2.firebasestorage.app',
  );
}
