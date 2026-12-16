import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'board_service.dart';
import 'firebase_options.dart';
import 'login_screen.dart';
import 'profile_gate.dart';

const useEmulators = bool.fromEnvironment('USE_EMULATORS');
const green = Color(0xff18574b);

Future<FirebaseApp> initialize() {
  if (useEmulators) {
    return Firebase.initializeApp(demoProjectId: 'demo-campus-board');
  }
  return Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final startup = initialize();
  runApp(
    MaterialApp(
      title: 'Campus Board',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        scaffoldBackgroundColor: const Color(0xfff7f8f4),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(72, 48),
            backgroundColor: green,
          ),
        ),
      ),
      home: SplashScreen(startup: startup),
    ),
  );
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.startup});
  final Future<FirebaseApp> startup;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late Future<void> _initialization = _start(widget.startup);
  late AuthService _auth;
  late BoardService _board;

  Future<void> _start(Future<FirebaseApp> startup) async {
    final app = await startup;
    _auth = AuthService(app);
    _board = BoardService(app);
    if (useEmulators) {
      await _auth.useEmulator();
      _board.useEmulator();
    }
    await Future.delayed(const Duration(milliseconds: 1200));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Firebase could not start. Check your setup.'),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _initialization = _start(initialize());
                      });
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: green,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.forum_rounded, color: Color(0xffffd28a), size: 80),
                  SizedBox(height: 16),
                  Text(
                    'Campus Board',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 32,
                    ),
                  ),
                  SizedBox(height: 32),
                  SizedBox(
                    width: 110,
                    child: LinearProgressIndicator(
                      color: Color(0xffffd28a),
                      backgroundColor: Colors.white24,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return AuthGate(auth: _auth, board: _board);
      },
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.auth, required this.board});
  final AuthService auth;
  final BoardService board;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Future<void>? _registration;

  Future<void> _register(
    String email,
    String password,
    String first,
    String last,
  ) async {
    final credential = await widget.auth.register(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) throw FirebaseAuthException(code: 'missing-user');
    await widget.board.saveUserRecord(user.uid, first, last);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: widget.auth.authState,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Cannot read sign-in state. Restart and retry.'),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return LoginScreen(
            auth: widget.auth,
            register: (email, password, first, last) async {
              // Auth signs in before Firestore finishes saving the names.
              _registration = _register(email, password, first, last);
              try {
                await _registration;
              } on FirebaseAuthException {
                rethrow;
              } on FirebaseException {
                // ProfileGate checks the record and offers another try.
              } finally {
                _registration = null;
              }
            },
          );
        }
        return ProfileGate(
          key: ValueKey(user.uid),
          uid: user.uid,
          auth: widget.auth,
          board: widget.board,
          registration: _registration,
        );
      },
    );
  }
}
