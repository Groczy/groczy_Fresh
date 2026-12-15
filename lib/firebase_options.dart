import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => web;

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA2YHOWUAIiSP0O6RWKLr7pXzBbGFfeCGs',
    authDomain: 'groczy-9474a.firebaseapp.com',
    projectId: 'groczy-9474a',
    storageBucket: 'groczy-9474a.firebasestorage.app',
    messagingSenderId: '473000346453',
    appId: '1:473000346453:web:cd99e10f4cd847b955a5dc',
    measurementId: 'G-N5V84GCFCN',
  );
}
