import 'package:uuid/uuid.dart';

final _uuid = const Uuid();

class Loan {
  final String loanId;
  final String itemId;
  // Only records saved before borrower selection can have no user ID.
  final String? userId;
  final DateTime borrowedDateTime;
  final DateTime dueDateTime;

  Loan.load({
    required this.loanId,
    required this.userId,
    required this.borrowedDateTime,
    required this.dueDateTime,
    required this.itemId,
  });

  Loan({
    required String this.userId,
    required this.borrowedDateTime,
    required this.dueDateTime,
    required this.itemId,
  }) : loanId = _uuid.v4();

  Loan assignTo(String id) {
    return Loan.load(
      loanId: loanId,
      userId: id,
      itemId: itemId,
      borrowedDateTime: borrowedDateTime,
      dueDateTime: dueDateTime,
    );
  }

  factory Loan.fromJson(Map<String, dynamic> json) => Loan.load(
    loanId: json['loanId'] as String,
    itemId: json['itemId'] as String,
    userId: json['userId'] as String?,
    borrowedDateTime: DateTime.parse(json['borrowedDateTime'] as String),
    dueDateTime: DateTime.parse(json['dueDateTime'] as String),
  );

  Map<String, Object?> toJson() => {
    'loanId': loanId,
    'itemId': itemId,
    'userId': userId,
    'borrowedDateTime': borrowedDateTime.toString(),
    'dueDateTime': dueDateTime.toString(),
  };
}
