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
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB9xREVZVBCnq9-2nNmUcG96wkojae8iuU',
    appId: '1:971947737969:web:24581416be65bfeaaeecd0',
    messagingSenderId: '971947737969',
    projectId: 'stride-mobprog',
    authDomain: 'stride-mobprog.firebaseapp.com',
    storageBucket: 'stride-mobprog.firebasestorage.app',
    measurementId: 'G-5XK4NVCG6E',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAzZHIIRV9dsAIOBAQlMq6vFr4st8AbiZY',
    appId: '1:971947737969:android:976543c49f2f5912aeecd0',
    messagingSenderId: '971947737969',
    projectId: 'stride-mobprog',
    storageBucket: 'stride-mobprog.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDXT_DRe3G5d-_aI7fbPiJnsESq-V6C5Dg',
    appId: '1:971947737969:ios:43efbf85133a09a3aeecd0',
    messagingSenderId: '971947737969',
    projectId: 'stride-mobprog',
    storageBucket: 'stride-mobprog.firebasestorage.app',
    iosBundleId: 'com.example.kelompokStravaUasMoprog',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDXT_DRe3G5d-_aI7fbPiJnsESq-V6C5Dg',
    appId: '1:971947737969:ios:43efbf85133a09a3aeecd0',
    messagingSenderId: '971947737969',
    projectId: 'stride-mobprog',
    storageBucket: 'stride-mobprog.firebasestorage.app',
    iosBundleId: 'com.example.kelompokStravaUasMoprog',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyB9xREVZVBCnq9-2nNmUcG96wkojae8iuU',
    appId: '1:971947737969:web:c3e6bca635833effaeecd0',
    messagingSenderId: '971947737969',
    projectId: 'stride-mobprog',
    authDomain: 'stride-mobprog.firebaseapp.com',
    storageBucket: 'stride-mobprog.firebasestorage.app',
    measurementId: 'G-G9LS6SQBMS',
  );
}
