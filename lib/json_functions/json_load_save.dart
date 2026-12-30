import 'dart:convert';
import 'dart:io';

import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:equipment_loan_v1_starter_app/model/user.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class JSONLoadSave {
  JSONLoadSave(this.file);

  final File file;

  static Future<JSONLoadSave> open() async {
    final directory = await getApplicationDocumentsDirectory();
    final store = JSONLoadSave(File('${directory.path}/loans_v1.json'));
    if (!await store.file.exists()) {
      final fixture = await rootBundle.loadString('assets/legacy_loans.json');
      await store.file.writeAsString(fixture, flush: true);
    }
    return store;
  }

  Future<List<Loan>> read() async {
    final document =
        jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final entries = document['activeLoans'] as List<dynamic>;
    return entries
        .map((entry) => Loan.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<void> write(List<Loan> loans) async {
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({'version': 1, 'activeLoans': loans}),
      flush: true,
    );
    await temporary.rename(file.path);
  }

  // Keep the original loan file unchanged when a new user is added.
  File get usersFile => File('${file.parent.path}/loan_app_users.json');

  Future<List<User>> readUsers() async {
    if (!await usersFile.exists()) return [];
    final data = jsonDecode(await usersFile.readAsString()) as List<dynamic>;
    return data
        .map((entry) => User.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<void> writeUsers(List<User> users) async {
    final temporary = File('${usersFile.path}.tmp');
    await temporary.writeAsString(jsonEncode(users), flush: true);
    await temporary.rename(usersFile.path);
  }
}
