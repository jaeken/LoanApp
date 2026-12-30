import 'model/loan.dart';
import 'model/user.dart';

const loanLimit = 2;

int loanCount(List<Loan> loans, String userId) {
  // Overdue items stay in this list until they are returned.
  return loans.where((loan) => loan.userId == userId).length;
}

User? findBorrower(List<User> users, String? userId) {
  for (final user in users) {
    if (user.id == userId) return user;
  }
  return null;
}

String? loanError(
  List<Loan> loans,
  List<User> users,
  String itemId,
  String? userId, {
  Loan? existing,
}) {
  if (existing == null) {
    if (loans.any((loan) => loan.itemId == itemId)) {
      return 'This item is already on loan.';
    }
    if (loans.any((loan) => findBorrower(users, loan.userId) == null)) {
      return 'Open Active Loans and assign or return the unlinked items first.';
    }
  } else if (!loans.contains(existing) ||
      existing.itemId != itemId ||
      findBorrower(users, existing.userId) != null) {
    return 'This loan is no longer waiting for a borrower.';
  }

  if (userId == null || findBorrower(users, userId) == null) {
    return 'Choose a registered borrower.';
  }
  if (loanCount(loans, userId) >= loanLimit) {
    return 'This user has 2 active loans. Return one before borrowing again.';
  }
  return null;
}
