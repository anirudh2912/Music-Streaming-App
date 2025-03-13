import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: 'AIzaSyBH-CgRCqqZtFT3UOo9ToyqYLsh5hk6IcY',
      appId: '1:787418417884:web:860a7a2c745444af408219',
      messagingSenderId: '787418417884',
      projectId: 'websonic-f6271',
      storageBucket: 'websonic-f6271.appspot.com',
      databaseURL: 'https://websonic-f6271-default-rtdb.firebaseio.com',
    );
  }
}