import 'dart:io';

import 'package:equipment_loan_v1_starter_app/data/loan_store.dart';
import 'package:equipment_loan_v1_starter_app/main.dart';
import 'package:equipment_loan_v1_starter_app/model/user.dart';
import 'package:equipment_loan_v1_starter_app/screens/add_user_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const student = User(id: 'S101', name: 'Amy Grech', role: 'Student');

  testWidgets('Users opens from the drawer and closes it', (tester) async {
    await tester.pumpWidget(const MainApp());
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Users'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.widgetWithText(AppBar, 'Users'), findsOneWidget);
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('Reject empty fields and duplicate IDs', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AddUserScreen(users: [student])),
    );
    await tester.tap(find.text('Save User'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a full name'), findsOneWidget);
    expect(find.text('Enter an ID'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, ' s101 ');
    await tester.tap(find.text('Save User'));
    await tester.pumpAndSettle();
    expect(find.text('This ID is already registered'), findsOneWidget);
  });

  testWidgets('Cancel and save return the correct result', (tester) async {
    User? result = student;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await Navigator.push<User>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddUserScreen(users: []),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await tap('Open');
    await tap('Cancel');
    expect(result, isNull);
    await tap('Open');
    await tester.enterText(find.byType(TextFormField).first, ' Mark Vella ');
    await tester.enterText(find.byType(TextFormField).last, ' l201 ');
    await tap('Student');
    await tap('Lecturer');
    await tap('Save User');
    expect(result?.name, 'Mark Vella');
    expect(result?.id, 'L201');
    expect(result?.role, 'Lecturer');
  });

  test(
    'Reopening the store restores users and preserves existing loans',
    () async {
      final directory = await Directory.systemTemp.createTemp('loan_app_test_');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/loans_v1.json');
      const original = '{"version":1,"activeLoans":[]}';
      await file.writeAsString(original);
      final store = await LoanStore.open(directory: directory);
      addTearDown(store.close);
      expect(store.readUsers(), isEmpty);
      await store.writeUsers([student]);
      const lecturer = User(id: 'L201', name: 'Mark Vella', role: 'Lecturer');
      await store.writeUsers([student, lecturer]);
      await store.close();
      final reopened = await LoanStore.open(directory: directory);
      addTearDown(reopened.close);
      final saved = reopened.readUsers();
      expect(saved.map((u) => u.id), ['S101', 'L201']);
      expect(saved.last.role, 'Lecturer');
      expect(await file.readAsString(), original);
    },
  );
}
