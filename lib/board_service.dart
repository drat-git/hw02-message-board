import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

class BoardService {
  BoardService(FirebaseApp app) : _db = FirebaseFirestore.instanceFor(app: app);

  final FirebaseFirestore _db;

  void useEmulator() {
    _db.useFirestoreEmulator('10.0.2.2', 8080);
  }

  Future<void> saveUserRecord(String uid, String firstName, String lastName) async {
    await _db.collection('users').doc(uid).set({
      'uid': uid,
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'role': 'student',
      'registrationDateTime': FieldValue.serverTimestamp(),
    });
  }

  Future<String?> getFirstName(String uid) async {
    final profile = await _db.collection('users').doc(uid).get();
    final data = profile.data();
    if (data == null) return null;
    if (data['uid'] != uid || data['role'] != 'student' ||
        data['firstName'] is! String || data['firstName'].trim().isEmpty ||
        data['lastName'] is! String || data['lastName'].trim().isEmpty ||
        data['registrationDateTime'] is! Timestamp) {
      throw const FormatException('Incomplete profile');
    }
    return data['firstName'];
  }
}
