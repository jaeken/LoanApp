import 'dart:convert';
import 'dart:io';

import 'package:equipment_loan_v1_starter_app/data/loan_store.dart';
import 'package:equipment_loan_v1_starter_app/loan_rules.dart';
import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:equipment_loan_v1_starter_app/model/user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  const student = User(id: 'S101', name: 'Amy Grech', role: 'Student');
  final loan = Loan(
    itemId: 'ACM-01',
    userId: student.id,
    borrowedDateTime: DateTime(2026, 1, 1, 9),
    dueDateTime: DateTime(2026, 1, 3, 9),
    photoPath: 'photos/camera.jpg',
  );

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('loan_store_');
    addTearDown(() => folder.delete(recursive: true));
  });

  Future<LoanStore> openStore() async {
    final store = await LoanStore.open(directory: folder);
    addTearDown(store.close);
    return store;
  }

  test(
    'A fresh install saves the borrower, dates and optional photo path',
    () async {
      final store = await openStore();
      expect(store.read(), isEmpty);
      expect(store.readUsers(), isEmpty);
      await store.writeUsers([student]);
      await store.write([loan]);
      await store.close();

      final reopened = await openStore();
      expect(reopened.read().single.toJson(), loan.toJson());
      expect(reopened.readUsers().single.toJson(), student.toJson());
    },
  );

  test(
    'Returning the last imported item keeps it available after restart',
    () async {
      final file = File('${folder.path}/loans_v1.json');
      final usersFile = File('${folder.path}/loan_app_users.json');
      final original = jsonEncode({
        'version': 1,
        'activeLoans': [loan],
      });
      await file.writeAsString(original);
      await usersFile.writeAsString(jsonEncode([student]));
      final store = await openStore();
      expect(store.read().single.userId, store.readUsers().single.id);
      await store.write([]);
      await store.close();

      final reopened = await openStore();
      expect(reopened.read(), isEmpty);
      expect(
        loanError(
          reopened.read(),
          reopened.readUsers(),
          loan.itemId,
          student.id,
        ),
        isNull,
      );
      expect(await file.readAsString(), original);
      expect(await usersFile.readAsString(), jsonEncode([student]));
    },
  );

  test('A failed import can be retried after fixing the users file', () async {
    final usersFile = File('${folder.path}/loan_app_users.json');
    await usersFile.writeAsString('invalid');
    await expectLater(openStore(), throwsFormatException);
    expect(await usersFile.readAsString(), 'invalid');
    await usersFile.writeAsString(jsonEncode([student]));
    final store = await openStore();
    expect(store.readUsers().single.id, student.id);
  });
}
