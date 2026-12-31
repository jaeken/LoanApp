import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../condition_photo.dart';
import '../loan_rules.dart';
import '../model/loan.dart';
import '../model/user.dart';
import 'camera_screen.dart';

class LoanSelection {
  final String userId;
  final Uint8List? photo;

  const LoanSelection(this.userId, this.photo);
}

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
  State<NewLoanScreen> createState() {
    return _NewLoanScreenState();
  }
}

class _NewLoanScreenState extends State<NewLoanScreen> {
  String? selectedId;

  Uint8List? photo;

  Future<void> takePhoto() async {
    final result = await Navigator.push<Uint8List>(
      context,
      MaterialPageRoute(builder: (context) => const CameraScreen()),
    );

    if (mounted && result != null) {
      setState(() {
        photo = result;
      });
    }
  }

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

              onChanged: (value) {
                setState(() {
                  selectedId = value;
                });
              },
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

            if (oldLoan == null) ...[
              Text(
                'Condition photo (optional)',
                style: theme.textTheme.titleMedium,
              ),

              if (photo != null) ConditionPhoto(photo!),

              Wrap(
                spacing: 8,

                children: [
                  OutlinedButton.icon(
                    onPressed: takePhoto,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(photo == null ? 'Take photo' : 'Retake photo'),
                  ),

                  if (photo != null)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          photo = null;
                        });
                      },
                      child: const Text('Remove photo'),
                    ),
                ],
              ),

              const SizedBox(height: 16),
            ],

            FilledButton(
              onPressed: error == null
                  ? () => Navigator.pop(
                      context,
                      LoanSelection(selectedId!, photo),
                    )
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
