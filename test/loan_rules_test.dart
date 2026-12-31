import 'dart:io';

import 'package:equipment_loan_v1_starter_app/data/loan_store.dart';
import 'package:equipment_loan_v1_starter_app/loan_rules.dart';
import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:equipment_loan_v1_starter_app/model/user.dart';
import 'package:equipment_loan_v1_starter_app/screens/new_loan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const users = [
    User(id: 'S101', name: 'Amy Grech', role: 'Student'),

    User(id: 'L201', name: 'Amy Grech', role: 'Lecturer'),
  ];

  final now = DateTime.now();

  Loan example(String itemId, int hoursUntilDue) {
    final due = now.add(Duration(hours: hoursUntilDue));

    return Loan(
      itemId: itemId,
      userId: 'S101',
      borrowedDateTime: due.subtract(const Duration(hours: 48)),
      dueDateTime: due,
    );
  }

  test(
    'Select a registered user and prevent a second loan of the same item',
    () {
      final loans = [example('TRI-01', 2)];

      expect(loanError(loans, users, 'LPT-01', null), isNotNull);

      expect(loanError(loans, users, 'LPT-01', 'UNKNOWN'), isNotNull);

      expect(loanError(loans, users, 'TRI-01', 'L201'), contains('already'));

      expect(loanError(loans, users, 'LPT-01', 'S101'), isNull);
    },
  );

  test('Overdue loans count, names may match, and a return frees a slot', () {
    final loans = [example('TRI-01', -1), example('MIC-01', 2)];

    expect(loanCount(loans, 'S101'), 2);

    expect(loanError(loans, users, 'LPT-01', 'S101'), contains('2 active'));

    expect(loanError(loans, users, 'LPT-01', 'L201'), isNull);

    loans.removeAt(0);

    expect(loanError(loans, users, 'TRI-01', 'S101'), isNull);
  });

  test(
    'Assign a V1 loan once, preserve dates, and reload its borrower',
    () async {
      final directory = await Directory.systemTemp.createTemp('loan_link_');

      addTearDown(() => directory.delete(recursive: true));

      final file = File('${directory.path}/loans_v1.json');

      await file.writeAsString(
        '{"version":1,"activeLoans":[{'
        '"loanId":"old-1","itemId":"ACM-01",'
        '"borrowedDateTime":"2026-01-01 09:00:00.000",'
        '"dueDateTime":"2026-01-03 09:00:00.000"}]}',
      );

      final store = await LoanStore.open(directory: directory);

      addTearDown(store.close);

      final old = store.read().single;

      expect(old.userId, isNull);

      expect(loanError([old], users, 'TRI-01', 'S101'), contains('assign'));

      expect(
        loanError([old], users, old.itemId, 'S101', existing: old),
        isNull,
      );

      final full = [old, example('TRI-01', 2), example('MIC-01', -2)];

      expect(
        loanError(full, users, old.itemId, 'S101', existing: old),
        contains('2 active'),
      );

      await store.write([old.assignTo('S101'), example('TRI-01', 3)]);

      await store.close();

      final reopened = await LoanStore.open(directory: directory);

      addTearDown(reopened.close);

      final saved = reopened.read();

      expect(saved.first.userId, 'S101');

      expect(saved.first.loanId, old.loanId);

      expect(saved.first.borrowedDateTime, old.borrowedDateTime);

      expect(saved.first.dueDateTime, old.dueDateTime);

      expect(
        loanError(saved, users, old.itemId, 'L201', existing: saved.first),
        isNotNull,
      );

      expect(loanError(saved, users, 'MIC-01', 'S101'), contains('2 active'));
    },
  );

  testWidgets('Switch from a full borrower to an eligible borrower', (
    tester,
  ) async {
    User? chosen;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final result = await Navigator.push<LoanSelection>(
                  context,

                  MaterialPageRoute(
                    builder: (context) => NewLoanScreen(
                      itemId: 'LPT-01',
                      itemName: 'Dell Laptop',
                      users: users,

                      loans: [example('TRI-01', -2), example('MIC-01', 1)],
                    ),
                  ),
                );

                chosen = findBorrower(users, result?.userId);

                expect(result?.photo, isNull);
              },

              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    final confirm = find.widgetWithText(FilledButton, 'Confirm loan');

    await tap(find.text('Open'));

    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tap(find.byType(DropdownButtonFormField<String>));

    await tap(find.textContaining('S101').last);

    expect(find.textContaining('Return one'), findsOneWidget);

    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tap(find.byType(DropdownButtonFormField<String>));

    await tap(find.textContaining('L201').last);

    expect(find.text('0 of 2 active loans'), findsOneWidget);

    await tap(confirm);

    expect(chosen?.id, 'L201');
  });
}
