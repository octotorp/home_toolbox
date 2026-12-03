// File generated for Home Toolbox Flutter application.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Платформні налаштування Firebase для застосунку "Home Toolbox" (Варіант 22).
/// Проєкт: home-toolbox-pvl-2026 (Web, Android, iOS, Windows, macOS, Linux).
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
        return linux;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDd9YHU-uAaxp4vhhyC-AZ0EkRQJWABgNE',
    appId: '1:799951992556:web:5ae03af9a00047825897c9',
    messagingSenderId: '799951992556',
    projectId: 'home-toolbox-pvl-2026',
    authDomain: 'home-toolbox-pvl-2026.firebaseapp.com',
    storageBucket: 'home-toolbox-pvl-2026.firebasestorage.app',
    measurementId: 'G-8J3F12JKWS',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDd9YHU-uAaxp4vhhyC-AZ0EkRQJWABgNE',
    appId: '1:799951992556:android:87b61a25d4e3f2e1b2c3d4',
    messagingSenderId: '799951992556',
    projectId: 'home-toolbox-pvl-2026',
    storageBucket: 'home-toolbox-pvl-2026.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDd9YHU-uAaxp4vhhyC-AZ0EkRQJWABgNE',
    appId: '1:799951992556:ios:76a50b34c5d4e3f2c3d4e5',
    messagingSenderId: '799951992556',
    projectId: 'home-toolbox-pvl-2026',
    storageBucket: 'home-toolbox-pvl-2026.firebasestorage.app',
    iosBundleId: 'ua.edu.lpnu.hometoolbox',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDd9YHU-uAaxp4vhhyC-AZ0EkRQJWABgNE',
    appId: '1:799951992556:ios:76a50b34c5d4e3f2c3d4e5',
    messagingSenderId: '799951992556',
    projectId: 'home-toolbox-pvl-2026',
    storageBucket: 'home-toolbox-pvl-2026.firebasestorage.app',
    iosBundleId: 'ua.edu.lpnu.hometoolbox',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDd9YHU-uAaxp4vhhyC-AZ0EkRQJWABgNE',
    appId: '1:799951992556:web:5ae03af9a00047825897c9',
    messagingSenderId: '799951992556',
    projectId: 'home-toolbox-pvl-2026',
    authDomain: 'home-toolbox-pvl-2026.firebaseapp.com',
    storageBucket: 'home-toolbox-pvl-2026.firebasestorage.app',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyDd9YHU-uAaxp4vhhyC-AZ0EkRQJWABgNE',
    appId: '1:799951992556:web:5ae03af9a00047825897c9',
    messagingSenderId: '799951992556',
    projectId: 'home-toolbox-pvl-2026',
    authDomain: 'home-toolbox-pvl-2026.firebaseapp.com',
    storageBucket: 'home-toolbox-pvl-2026.firebasestorage.app',
  );
}
