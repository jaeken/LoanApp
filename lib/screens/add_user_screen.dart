import 'package:flutter/material.dart';

import '../model/user.dart';

class AddUserScreen extends StatefulWidget {
  final List<User> users;

  const AddUserScreen({super.key, required this.users});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final idController = TextEditingController();
  String role = 'Student';

  @override
  void dispose() {
    nameController.dispose();
    idController.dispose();
    super.dispose();
  }

  void saveUser() {
    if (!formKey.currentState!.validate()) return;

    final user = User(
      id: idController.text.trim().toUpperCase(),
      name: nameController.text.trim(),
      role: role,
    );

    Navigator.pop(context, user);
  }

  @override
  Widget build(BuildContext context) {
    final darkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add User'),
        backgroundColor: darkMode
            ? Colors.blueGrey.shade900
            : Colors.blue.shade800,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a full name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: idController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Student or staff ID',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final id = (value ?? '').trim().toUpperCase();
                  if (id.isEmpty) return 'Enter an ID';
                  if (widget.users.any((user) => user.id == id)) {
                    return 'This ID is already registered';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Student', child: Text('Student')),
                  DropdownMenuItem(value: 'Lecturer', child: Text('Lecturer')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => role = value);
                },
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: saveUser, child: const Text('Save User')),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
