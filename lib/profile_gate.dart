import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'board_service.dart';
import 'login_screen.dart';
import 'board_screen.dart';

class ProfileGate extends StatefulWidget {
  const ProfileGate({
    super.key,
    required this.uid,
    required this.auth,
    required this.board,
    required this.registration,
  });
  final String uid;
  final AuthService auth;
  final BoardService board;
  final Future<void>? registration;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  late Future<String?> _profile = _load();
  bool _busy = false;
  String _error = '';

  Future<String?> _load() async {
    await widget.registration;
    return widget.board.getFirstName(widget.uid);
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.board.saveUserRecord(widget.uid, _first.text, _last.text);
      if (mounted) {
        setState(() => _profile = widget.board.getFirstName(widget.uid));
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not save your profile. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return BoardScreen(
            auth: widget.auth,
            board: widget.board,
            uid: widget.uid,
            name: snapshot.data!,
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Your profile')),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (snapshot.hasError) ...[
                Text(
                  widget.registration == null
                      ? 'Could not read your profile.'
                      : 'Account created, profile not saved.',
                ),
                FilledButton(
                  onPressed: () => setState(
                    () => _profile = widget.board.getFirstName(widget.uid),
                  ),
                  child: const Text('Retry'),
                ),
              ] else ...[
                const Text(
                  'Account created, profile not saved. Enter your names to finish.',
                ),
                const SizedBox(height: 16),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      NameField(controller: _first, label: 'First name'),
                      NameField(controller: _last, label: 'Last name'),
                    ],
                  ),
                ),
                if (_error.isNotEmpty) Text(_error),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Saving…' : 'Save profile'),
                ),
              ],
              TextButton(
                onPressed: _busy
                    ? null
                    : () async {
                        try {
                          await widget.auth.signOut();
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Could not sign out. Try again.'),
                              ),
                            );
                          }
                        }
                      },
                child: const Text('Sign out'),
              ),
            ],
          ),
        );
      },
    );
  }
}
