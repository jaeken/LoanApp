import 'dart:convert';
import 'dart:io';

import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:equipment_loan_v1_starter_app/model/user.dart';
import 'package:flutter/services.dart';

class JSONLoadSave {
  JSONLoadSave(this.file);

  final File file;

  // Only used when importing the original files into Hive.
  Future<List<Loan>> read() async {
    final text = await file.exists()
        ? await file.readAsString()
        : await rootBundle.loadString('assets/legacy_loans.json');
    final document = jsonDecode(text) as Map<String, dynamic>;
    final entries = document['activeLoans'] as List<dynamic>;
    return entries
        .map((entry) => Loan.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  File get usersFile => File('${file.parent.path}/loan_app_users.json');

  Future<List<User>> readUsers() async {
    if (!await usersFile.exists()) return [];
    final data = jsonDecode(await usersFile.readAsString()) as List<dynamic>;
    return data
        .map((entry) => User.fromJson(entry as Map<String, dynamic>))
        .toList();
  }
}
