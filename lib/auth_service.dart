import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class AuthService {
  AuthService(FirebaseApp app) : _auth = FirebaseAuth.instanceFor(app: app);

  final FirebaseAuth _auth;
  late final Stream<User?> authState = _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> useEmulator() => _auth.useAuthEmulator('10.0.2.2', 9099);

  Future<UserCredential> register({
    required String email,
    required String password,
  }) {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => _auth.signOut();
}
