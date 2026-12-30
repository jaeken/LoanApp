import 'package:flutter/material.dart';

import '../loan_rules.dart';
import '../model/loan.dart';
import '../model/user.dart';

class NewLoanScreen extends StatefulWidget {
  final String itemId;
  final String itemName;
  final List<User> users;
  final List<Loan> loans;
  final Loan? existing;

  const NewLoanScreen({
    super.key,
    required this.itemId,
    required this.itemName,
    required this.users,
    required this.loans,
    this.existing,
  });

  @override
  State<NewLoanScreen> createState() => _NewLoanScreenState();
}

class _NewLoanScreenState extends State<NewLoanScreen> {
  String? selectedId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final oldLoan = widget.existing;
    final error = loanError(
      widget.loans,
      widget.users,
      widget.itemId,
      selectedId,
      existing: oldLoan,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(oldLoan == null ? 'New Loan' : 'Assign borrower'),
        backgroundColor: theme.brightness == Brightness.dark
            ? Colors.blueGrey.shade900
            : Colors.blue.shade800,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.inventory_2),
                title: Text(widget.itemName),
                subtitle: Text(widget.itemId),
              ),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Borrower',
                border: OutlineInputBorder(),
              ),
              items: widget.users.map((user) {
                return DropdownMenuItem(
                  value: user.id,
                  child: Text(
                    '${user.id} · ${user.name}',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (value) => setState(() => selectedId = value),
            ),
            const SizedBox(height: 10),
            if (selectedId != null)
              Text(
                '${loanCount(widget.loans, selectedId!)} of $loanLimit active loans',
              ),
            if (selectedId != null && error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 24),
            Text(
              oldLoan == null
                  ? 'Loan period: 48 hours from confirmation'
                  : 'The original borrowing and due times will stay the same.',
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: error == null
                  ? () => Navigator.pop(context, selectedId)
                  : null,
              child: Text(oldLoan == null ? 'Confirm loan' : 'Assign borrower'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
