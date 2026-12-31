import 'dart:typed_data';

import 'package:uuid/uuid.dart';

final _uuid = const Uuid();

class Loan {
  final String loanId;
  final String itemId;
  final String? userId;
  final String? photoPath;
  final Uint8List? photoBytes;
  final DateTime borrowedDateTime;
  final DateTime dueDateTime;

  Loan.load({
    required this.loanId,
    required this.userId,
    required this.borrowedDateTime,
    required this.dueDateTime,
    required this.itemId,
    this.photoPath,
    this.photoBytes,
  });

  Loan({
    required String this.userId,
    required this.borrowedDateTime,
    required this.dueDateTime,
    required this.itemId,
    this.photoPath,
    this.photoBytes,
  }) : loanId = _uuid.v4();

  Loan assignTo(String id) {
    return Loan.load(
      loanId: loanId,
      userId: id,
      itemId: itemId,
      photoPath: photoPath,
      photoBytes: photoBytes,
      borrowedDateTime: borrowedDateTime,
      dueDateTime: dueDateTime,
    );
  }

  factory Loan.fromJson(Map<String, dynamic> json) => Loan.load(
    loanId: json['loanId'] as String,
    itemId: json['itemId'] as String,
    userId: json['userId'] as String?,
    photoPath: json['photoPath'] as String?,
    photoBytes: json['photoBytes'] == null
        ? null
        : Uint8List.fromList((json['photoBytes'] as List).cast<int>()),
    borrowedDateTime: DateTime.parse(json['borrowedDateTime'] as String),
    dueDateTime: DateTime.parse(json['dueDateTime'] as String),
  );

  Map<String, Object?> toJson() => {
    'loanId': loanId,
    'itemId': itemId,
    'userId': userId,
    'photoPath': photoPath,
    if (photoBytes != null) 'photoBytes': photoBytes,
    'borrowedDateTime': borrowedDateTime.toString(),
    'dueDateTime': dueDateTime.toString(),
  };
}
