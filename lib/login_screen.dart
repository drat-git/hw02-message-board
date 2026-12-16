import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth, required this.register});
  final AuthService auth;
  final Future<void> Function(String, String, String, String) register;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  bool _registering = false;
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      if (_registering) {
        await widget.register(
          _email.text,
          _password.text,
          _first.text,
          _last.text,
        );
      } else {
        await widget.auth.signIn(email: _email.text, password: _password.text);
      }
    } on FirebaseAuthException catch (error) {
      String message = 'Check your email and password and try again.';
      if (error.code == 'network-request-failed') {
        message = 'Check your connection and try again.';
      } else if (error.code == 'email-already-in-use') {
        message = 'This email already has an account. Try signing in.';
      } else if (error.code == 'weak-password') {
        message = 'Choose a stronger password with at least 6 characters.';
      } else if (error.code == 'too-many-requests') {
        message = 'Too many attempts. Wait a minute and try again.';
      } else if (error.code == 'operation-not-allowed') {
        message = 'Email sign-in is unavailable right now.';
      }
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(
                      Icons.forum_rounded,
                      size: 50,
                      color: Color(0xff18574b),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _registering ? 'Create account' : 'Campus Board',
                    style: Theme.of(context).textTheme.headlineLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _registering
                        ? 'Your first name will appear on your posts.'
                        : 'Sign in to see what your classmates posted.',
                  ),
                  const SizedBox(height: 28),
                  if (_registering) ...[
                    NameField(controller: _first, label: 'First name'),
                    NameField(controller: _last, label: 'Last name'),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: validateEmail,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Enter a password';
                      }
                      if (_registering && value.length < 6) {
                        return 'Use at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(
                      _busy
                          ? 'Please wait…'
                          : _registering
                          ? 'Register'
                          : 'Sign in',
                    ),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () {
                            _formKey.currentState!.reset();
                            setState(() {
                              _registering = !_registering;
                              _error = '';
                            });
                          },
                    child: Text(
                      _registering
                          ? 'Already registered? Sign in'
                          : 'Create account',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String? validateEmail(String? value) {
  if (value == null ||
      !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
    return 'Enter an email like student@example.com';
  }
  return null;
}

class NameField extends StatelessWidget {
  const NameField({super.key, required this.controller, required this.label});
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Enter your ${label.toLowerCase()}';
          }
          if (value.trim().length > 40) return 'Use up to 40 characters';
          return null;
        },
      ),
    );
  }
}
