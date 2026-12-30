import 'package:equipment_loan_v1_starter_app/json_functions/json_load_save.dart';
import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:equipment_loan_v1_starter_app/model/user.dart';
import 'package:equipment_loan_v1_starter_app/screens/add_user_screen.dart';
import 'package:equipment_loan_v1_starter_app/screens/new_loan_screen.dart';
import 'package:equipment_loan_v1_starter_app/loan_rules.dart';
import 'package:flutter/material.dart';

var equipment = <String, String>{
  'ACM-01': 'Action Camera',
  'TRI-01': 'Travel tripod',
  'MIC-01': 'Shure microphone',
  'LPT-01': 'Dell Laptop',
  'AUD-01': 'Audio recorder',
  'GIM-01': 'Handheld gimbal',
};

void main() {
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() {
    return _MainAppState();
  }
}

class _MainAppState extends State<MainApp> {
  bool darkMode = false;

  void changeTheme(bool value) {
    setState(() {
      darkMode = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LoanApp',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.light,
      ),

      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
      ),

      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,

      home: LoanDesk(darkMode: darkMode, changeTheme: changeTheme),
    );
  }
}

class LoanDesk extends StatefulWidget {
  final bool darkMode;
  final void Function(bool) changeTheme;

  const LoanDesk({
    super.key,
    required this.darkMode,
    required this.changeTheme,
  });

  @override
  State<LoanDesk> createState() {
    return _LoanDeskState();
  }
}

class _LoanDeskState extends State<LoanDesk> {
  //switch to generate 200 entries for profiling and testing
  var largeCatalogue = false;

  int screen = 0;
  JSONLoadSave? jsonLoadSave;
  bool saving = false;
  List<Loan> loans = [];
  List<User> users = [];
  bool loadingUsers = true;
  bool savingUser = false;
  bool userLoadFailed = false;

  @override
  void initState() {
    super.initState();
    load();

    if (largeCatalogue) {
      equipment.addAll({
        for (var i = 1; i <= 200; i++) 'KIT-$i': 'Media kit $i',
      });
    }
  }

  Future<void> load() async {
    try {
      final openedJSON = await JSONLoadSave.open();
      final savedLoans = await openedJSON.read();

      if (!mounted) return;

      setState(() {
        jsonLoadSave = openedJSON;
        loans = savedLoans;
      });
      await loadUsers(openedJSON);
    } catch (e) {
      debugPrint('Error loading loans: $e');

      if (!mounted) return;
      setState(() {
        loadingUsers = false;
        userLoadFailed = true;
      });
    }
  }

  Future<void> save(List<Loan> updated) async {
    if (jsonLoadSave == null || saving) return;

    setState(() => saving = true);

    try {
      await jsonLoadSave!.write(updated);

      if (!mounted) return;

      setState(() {
        loans = updated;
      });

      debugPrint('Successfully saved ${loans.length} loans');
    } catch (e) {
      debugPrint('Error saving loans: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the change. Try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Future<void> borrow(String itemId, {Loan? existing}) async {
    if (saving ||
        loadingUsers ||
        savingUser ||
        userLoadFailed ||
        jsonLoadSave == null) {
      return;
    }
    if (existing == null && isOnLoan(itemId)) return;
    if (users.isEmpty) {
      await addUser();
      if (!mounted || users.isEmpty) return;
    }

    if (existing == null &&
        loans.any((loan) => findBorrower(users, loan.userId) == null)) {
      setState(() => screen = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Assign or return the unlinked loans before borrowing.',
          ),
        ),
      );
      return;
    }

    final userId = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => NewLoanScreen(
          itemId: itemId,
          itemName: equipment[itemId] ?? itemId,
          users: users,
          loans: loans,
          existing: existing,
        ),
      ),
    );
    if (!mounted || userId == null || saving) return;

    // Check again before saving, even though the form also checks the limit.
    final error = loanError(loans, users, itemId, userId, existing: existing);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    if (existing != null) {
      final updated = [...loans];
      updated[loans.indexOf(existing)] = existing.assignTo(userId);
      await save(updated);
      return;
    }

    final now = DateTime.now();
    final loan = Loan(
      itemId: itemId,
      userId: userId,
      borrowedDateTime: now,
      dueDateTime: now.add(const Duration(hours: 48)),
    );
    await save([...loans, loan]);
  }

  bool isOnLoan(String itemId) => loans.any((loan) => loan.itemId == itemId);

  Future<void> returnLoan(Loan loan) async {
    if (saving) return;

    await save(loans.where((entry) => entry.loanId != loan.loanId).toList());
  }

  Widget buildCatalogue() {
    final entries = equipment.entries.toList();
    final colours = Theme.of(context).colorScheme;

    const icons = {
      'ACM-01': Icons.photo_camera,
      'TRI-01': Icons.settings_input_antenna,
      'MIC-01': Icons.mic,
      'LPT-01': Icons.laptop,
      'AUD-01': Icons.graphic_eq,
      'GIM-01': Icons.videocam,
    };

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final item = entries[index];
        final onLoan = isOnLoan(item.key);

        final availableColour = widget.darkMode
            ? Colors.green.shade200
            : Colors.green.shade800;

        final statusColour = onLoan ? colours.error : availableColour;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            isThreeLine: true,

            leading: CircleAvatar(
              backgroundColor: colours.primaryContainer,
              foregroundColor: colours.onPrimaryContainer,
              child: Icon(icons[item.key] ?? Icons.inventory_2),
            ),

            title: Text(
              item.value,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),

            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.key),

                Text(
                  onLoan ? '● On loan' : '● Available',
                  style: TextStyle(color: statusColour),
                ),
              ],
            ),

            trailing: FilledButton(
              onPressed:
                  saving ||
                      loadingUsers ||
                      savingUser ||
                      userLoadFailed ||
                      jsonLoadSave == null ||
                      onLoan
                  ? null
                  : () => borrow(item.key),
              child: const Text('Borrow'),
            ),
          ),
        );
      },
    );
  }

  Widget buildLoans() {
    if (loadingUsers) return const Center(child: CircularProgressIndicator());
    if (userLoadFailed) {
      return const Center(
        child: Text('Could not load loans or users. Restart to retry.'),
      );
    }
    if (loans.isEmpty) return const Center(child: Text('No active loans'));

    return ListView.builder(
      itemCount: loans.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final loan = loans[index];
        final name = equipment[loan.itemId] ?? loan.itemId;
        final user = findBorrower(users, loan.userId);
        final overdue = loan.dueDateTime.isBefore(DateTime.now());

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: Theme.of(context).textTheme.titleLarge),
                Text(loan.itemId),
                const SizedBox(height: 12),
                Text(
                  user == null
                      ? 'No linked borrower'
                      : 'Borrower: ${user.name} (${user.id})',
                ),
                Text('Borrowed: ${formatDueTime(loan.borrowedDateTime)}'),
                Text('Due: ${formatDueTime(loan.dueDateTime)}'),
                if (overdue)
                  Text(
                    'Overdue',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if (user == null)
                      OutlinedButton(
                        onPressed: saving || savingUser
                            ? null
                            : () => borrow(loan.itemId, existing: loan),
                        child: const Text('Assign borrower'),
                      ),
                    FilledButton(
                      onPressed: saving ? null : () => returnLoan(loan),
                      child: Text('Return', semanticsLabel: 'Return $name'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> loadUsers(JSONLoadSave store) async {
    try {
      final savedUsers = await store.readUsers();
      if (!mounted) return;
      setState(() {
        users = savedUsers;
        loadingUsers = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loadingUsers = false;
        userLoadFailed = true;
      });
    }
  }

  Future<void> addUser() async {
    final store = jsonLoadSave;
    if (store == null || loadingUsers || userLoadFailed || savingUser) return;

    final user = await Navigator.push<User>(
      context,
      MaterialPageRoute(builder: (context) => AddUserScreen(users: users)),
    );
    // Back and Cancel return null.
    if (!mounted || user == null) return;

    final updated = [...users, user];
    setState(() => savingUser = true);
    try {
      await store.writeUsers(updated);
      if (!mounted) return;
      setState(() => users = updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this user. Try again.')),
      );
    } finally {
      if (mounted) setState(() => savingUser = false);
    }
  }

  Widget buildUsers() {
    if (loadingUsers) return const Center(child: CircularProgressIndicator());
    if (userLoadFailed) {
      return const Center(
        child: Text('Could not load users. Restart to retry.'),
      );
    }
    if (users.isEmpty) {
      return const Center(child: Text('No users registered'));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              child: Text(
                user.name.isEmpty
                    ? '?'
                    : user.name.characters.first.toUpperCase(),
              ),
            ),

            title: Text(
              user.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),

            isThreeLine: true,
            subtitle: Text(
              '${user.role} · ${user.id}\n${loanCount(loans, user.id)} of $loanLimit active loans',
            ),
          ),
        );
      },
    );
  }

  void selectScreen(int index) {
    setState(() {
      screen = index;
    });

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Catalogue', 'Active Loans', 'Users'];
    final title = titles[screen];

    return Scaffold(
      appBar: AppBar(
        title: Text(title),

        backgroundColor: widget.darkMode
            ? Colors.blueGrey.shade900
            : Colors.blue.shade800,

        foregroundColor: Colors.white,

        actions: [
          if (screen == 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text('${equipment.length} items'),
            ),
          if (screen == 2 && !loadingUsers && !userLoadFailed)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                users.length == 1 ? '1 user' : '${users.length} users',
              ),
            ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: widget.darkMode
                    ? Colors.blueGrey.shade900
                    : Colors.blue.shade800,
              ),
              child: const Text(
                'LoanApp',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.inventory_2),
              title: const Text('Catalogue'),
              selected: screen == 0,
              onTap: () => selectScreen(0),
            ),

            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Active Loans'),
              selected: screen == 1,
              onTap: () => selectScreen(1),
            ),

            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Users'),
              selected: screen == 2,
              onTap: () => selectScreen(2),
            ),
            const Divider(),

            SwitchListTile(
              secondary: const Icon(Icons.dark_mode),
              title: const Text('Dark Mode'),
              value: widget.darkMode,
              onChanged: (value) {
                widget.changeTheme(value);
              },
            ),
          ],
        ),
      ),
      body: screen == 0
          ? buildCatalogue()
          : screen == 1
          ? buildLoans()
          : buildUsers(),
      floatingActionButton: screen == 2 && !loadingUsers && !userLoadFailed
          ? FloatingActionButton.extended(
              onPressed: savingUser ? null : addUser,
              icon: const Icon(Icons.add),
              label: Text(savingUser ? 'Saving...' : 'Add User'),
            )
          : null,
    );
  }

  String formatDueTime(DateTime dt) {
    final formats = MaterialLocalizations.of(context);
    final date = formats.formatMediumDate(dt);
    final time = formats.formatTimeOfDay(TimeOfDay.fromDateTime(dt));

    return '$date at $time';
  }
}
