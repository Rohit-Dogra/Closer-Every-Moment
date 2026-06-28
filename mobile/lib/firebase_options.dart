// Replace with output of: dart run flutterfire configure
// ignore_for_file: lines_longer_than_80_chars
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Add Firebase options for this platform.');
    }
  }

  /// Web (Chrome). Replace with values from Firebase Console → Project settings → Your apps → Web,
  /// or run: `dart run flutterfire configure` and select Web.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: '1:REPLACE:web:REPLACE',
    messagingSenderId: 'REPLACE',
    projectId: 'your-firebase-project',
    authDomain: 'your-firebase-project.firebaseapp.com',
    storageBucket: 'your-firebase-project.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: '1:REPLACE:android:REPLACE',
    messagingSenderId: 'REPLACE',
    projectId: 'your-firebase-project',
    storageBucket: 'your-firebase-project.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: '1:REPLACE:ios:REPLACE',
    messagingSenderId: 'REPLACE',
    projectId: 'your-firebase-project',
    storageBucket: 'your-firebase-project.appspot.com',
    iosBundleId: 'com.couple.companion',
  );
}
