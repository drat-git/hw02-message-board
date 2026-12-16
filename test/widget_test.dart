import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message_board/login_screen.dart';

void main() {
  test('Checks the email before sending it to Firebase', () {
    expect(validateEmail(''), isNotNull);
    expect(validateEmail('sam@'), isNotNull);
    expect(validateEmail(' sam@example.com '), isNull);
  });

  testWidgets('Names cannot be blank or longer than 40 characters', (
    tester,
  ) async {
    final key = GlobalKey<FormState>();
    final name = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: key,
            child: NameField(controller: name, label: 'First name'),
          ),
        ),
      ),
    );
    for (final input in ['   ', 'a' * 41, 'Maya']) {
      await tester.enterText(find.byType(TextFormField), input);
      expect(key.currentState!.validate(), input == 'Maya');
    }
    name.dispose();
  });
}
