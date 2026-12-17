import 'package:contacts_manager/features/contacts/presentation/screens/contact_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('empty form shows validation messages', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ContactFormScreen())),
    );

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Enter a valid phone number'), findsOneWidget);
  });
}