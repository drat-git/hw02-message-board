import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'board_service.dart';

class BoardScreen extends StatefulWidget {
  const BoardScreen({
    super.key,
    required this.auth,
    required this.board,
    required this.uid,
    required this.name,
  });
  final AuthService auth;
  final BoardService board;
  final String uid;
  final String name;

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  final _text = TextEditingController();
  late Stream<List<Message>> _messages = widget.board.messageBoard();
  String? _draftId;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_busy) return;
    final text = _text.text.trim();
    if (text.isEmpty) {
      _notice('Write a message first.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      // Keep the same document ID if this draft needs another try.
      _draftId ??= widget.board.newMessageId();
      await widget.board.postMessage(
        messageId: _draftId!,
        authorUid: widget.uid,
        authorName: widget.name,
        text: text,
      );
      if (mounted) {
        _text.clear();
        _draftId = null;
      }
    } on FirebaseException catch (error) {
      if (mounted) _notice(writeError(error.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _change(Message message, bool deleting) async {
    if (_busy) return;
    String text = message.text;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(deleting ? 'Delete this post?' : 'Edit post'),
        content: SingleChildScrollView(
          child: deleting
              ? Text(message.text)
              : TextFormField(
                  initialValue: message.text,
                  autofocus: true,
                  maxLength: 500,
                  maxLines: 4,
                  onChanged: (value) => text = value.trim(),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(deleting ? 'Delete' : 'Save'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    if (text.isEmpty) {
      _notice('A post cannot be empty.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (deleting) {
        await widget.board.deleteMessage(messageId: message.id);
      } else {
        await widget.board.editMessage(messageId: message.id, newText: text);
      }
    } on FirebaseException catch (error) {
      if (mounted) _notice(writeError(error.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await widget.auth.signOut();
    } catch (_) {
      if (mounted) _notice('Could not sign out. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _post(Message message) {
    final mine = message.authorUid == widget.uid;
    final date = message.createdAt;
    final time = date == null
        ? 'Sending…'
        : '${MaterialLocalizations.of(context).formatShortDate(date)}  ${TimeOfDay.fromDateTime(date).format(context)}';
    return Card(
      key: ValueKey(message.id),
      elevation: 0,
      color: mine ? const Color(0xffe0f0e8) : Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mine
                            ? '${message.authorName} (you)'
                            : message.authorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        message.edited ? '$time  •  edited' : time,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (mine) ...[
                  IconButton(
                    tooltip: 'Edit',
                    onPressed: _busy ? null : () => _change(message, false),
                    icon: const Icon(Icons.edit_outlined, size: 21),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    onPressed: _busy ? null : () => _change(message, true),
                    icon: const Icon(Icons.delete_outline, size: 22),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(message.text, style: const TextStyle(fontSize: 17)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff18574b),
        foregroundColor: Colors.white,
        title: const Text(
          'Campus Board',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: _busy ? null : _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            Expanded(
              child: StreamBuilder<List<Message>>(
                stream: _messages,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Could not load the board. Check your connection.',
                          ),
                          TextButton(
                            onPressed: () => setState(
                              () => _messages = widget.board.messageBoard(),
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final messages = snapshot.data!;
                  if (messages.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.forum_outlined,
                            size: 52,
                            color: Color(0xff18574b),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No posts yet',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text('Start the conversation below.'),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) => _post(messages[index]),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      enabled: !_busy,
                      maxLength: 500,
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Post as ${widget.name}',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: const Text('Post'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String writeError(String code) {
  if (code == 'permission-denied') {
    return 'You do not have permission to make this change.';
  }
  if (code == 'not-found') return 'This post has already been removed.';
  return 'Could not save the change. Check your connection and retry.';
}
