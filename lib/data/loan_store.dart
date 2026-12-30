import 'dart:io';

import 'package:equipment_loan_v1_starter_app/json_functions/json_load_save.dart';
import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:equipment_loan_v1_starter_app/model/user.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

class LoanStore {
  final Box<List> _box;

  LoanStore._(this._box);

  static Future<LoanStore> open({Directory? directory}) async {
    // Hive uses the browser's IndexedDB without a documents folder.
    if (kIsWeb) {
      final box = await Hive.openBox<List>('loan_app_v2');
      return LoanStore._(box);
    }

    final folder = directory ?? await getApplicationDocumentsDirectory();
    final box = await Hive.openBox<List>('loan_app_v2', path: folder.path);

    // An empty list after a return is still saved data.
    if (box.isEmpty) {
      try {
        final oldStore = JSONLoadSave(File('${folder.path}/loans_v1.json'));
        final loans = await oldStore.read();
        final users = await oldStore.readUsers();
        await box.putAll({
          'activeLoans': loans.map((loan) => loan.toJson()).toList(),
          'users': users.map((user) => user.toJson()).toList(),
        });
      } catch (e) {
        await box.close();
        rethrow;
      }
    }

    return LoanStore._(box);
  }

  List<Loan> read() {
    final entries = _box.get('activeLoans') ?? [];
    return entries
        .map((entry) => Loan.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
  }

  List<User> readUsers() {
    final entries = _box.get('users') ?? [];
    return entries
        .map((entry) => User.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
  }

  Future<void> write(List<Loan> loans) {
    return _box.put('activeLoans', loans.map((loan) => loan.toJson()).toList());
  }

  Future<void> writeUsers(List<User> users) {
    return _box.put('users', users.map((user) => user.toJson()).toList());
  }

  Future<void> close() => _box.close();
}
