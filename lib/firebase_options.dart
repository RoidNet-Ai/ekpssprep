// Firebase options for project roidnet-ai-2 (generated during keeper setup).
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBwYHVTPWmHRxO4RNeyPDhk6L1bxx8_ATk',
    appId: '1:538268608602:android:b17083f33c077a0ca75063',
    messagingSenderId: '538268608602',
    projectId: 'roidnet-ai-2',
    storageBucket: 'roidnet-ai-2.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCwz_RDRNvDmAIlJZxolHp2_QEASl7IlpM',
    appId: '1:538268608602:ios:4cc07b38fcb2ab86a75063',
    messagingSenderId: '538268608602',
    projectId: 'roidnet-ai-2',
    storageBucket: 'roidnet-ai-2.firebasestorage.app',
    iosBundleId: 'com.roidnet.ekpssprep',
  );
}
