import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

class BoardService {
  BoardService(FirebaseApp app) : _db = FirebaseFirestore.instanceFor(app: app);

  final FirebaseFirestore _db;

  void useEmulator() {
    _db.useFirestoreEmulator('10.0.2.2', 8180);
  }

  Future<void> saveUserRecord(
    String uid,
    String firstName,
    String lastName,
  ) async {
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
    if (data['uid'] != uid ||
        data['role'] != 'student' ||
        data['firstName'] is! String ||
        data['firstName'].trim().isEmpty ||
        data['lastName'] is! String ||
        data['lastName'].trim().isEmpty ||
        data['registrationDateTime'] is! Timestamp) {
      throw const FormatException('Incomplete profile');
    }
    return data['firstName'];
  }

  String newMessageId() => _db.collection('messages').doc().id;

  Future<void> postMessage({
    required String messageId,
    required String authorUid,
    required String authorName,
    required String text,
  }) async {
    await _db.collection('messages').doc(messageId).set({
      'authorUid': authorUid,
      'authorName': authorName,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Message>> messageBoard() {
    return _db.collection('messages').orderBy('createdAt').snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Message(
          doc.id,
          data['text'],
          data['authorUid'],
          data['authorName'],
          (data['createdAt'] as Timestamp?)?.toDate(),
          data['editedAt'] != null,
        );
      }).toList();
    });
  }

  Future<void> editMessage({
    required String messageId,
    required String newText,
  }) async {
    await _db.collection('messages').doc(messageId).update({
      'text': newText.trim(),
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteMessage({required String messageId}) async {
    await _db.collection('messages').doc(messageId).delete();
  }
}

class Message {
  final String id;
  final String text;
  final String authorUid;
  final String authorName;
  final DateTime? createdAt;
  final bool edited;

  Message(
    this.id,
    this.text,
    this.authorUid,
    this.authorName,
    this.createdAt,
    this.edited,
  );
}
