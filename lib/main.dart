import 'package:equipment_loan_v1_starter_app/json_functions/json_load_save.dart';
import 'package:equipment_loan_v1_starter_app/model/loan.dart';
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

      home: LoanDesk(
        darkMode: darkMode,
        changeTheme: changeTheme,
      ),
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
    } catch (e) {
      debugPrint('Error loading loans: $e');

      if (!mounted) return;
      //setState(() => loadError = 'Could not open saved loans.');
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
        const SnackBar(
          content: Text('Could not save the change. Try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Future<void> borrow(String itemId) async {
    // if (saving || isOnLoan(itemId)) return;
    final borrowedDateTime = DateTime.now();

    final loan = Loan(
      itemId: itemId,
      borrowedDateTime: borrowedDateTime,
      dueDateTime: borrowedDateTime.add(const Duration(hours: 48)),
    );

    await save([...loans, loan]);
  }

  bool isOnLoan(String itemId) =>
      loans.any((loan) => loan.itemId == itemId);

  Future<void> returnLoan(Loan loan) async {
    if (saving) return;

    await save(
      loans.where((entry) => entry.itemId != loan.itemId).toList(),
    );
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

      final statusColour = onLoan
          ? colours.error
          : availableColour;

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
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.key),

              Text(
                onLoan ? '● On loan' : '● Available',
                style: TextStyle(
                  color: statusColour,
                ),
              ),
            ],
          ),

          trailing: FilledButton(
            onPressed: saving || jsonLoadSave == null || onLoan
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
    if (loans.isEmpty) {
      return const Center(
        child: Text('No active loans'),
      );
    }

    return ListView.builder(
      itemCount: loans.length,
      padding: const EdgeInsets.all(12),
      itemBuilder: (context, index) {
        var loan = loans[index];

        return Card(
          child: ListTile(
            title: Text(equipment[loan.itemId] ?? loan.itemId),
            subtitle: Text(
              'Due ${formatDueTime(loan.dueDateTime)}',
            ),
            trailing: TextButton(
              onPressed: saving ? null : () => returnLoan(loan),
              child: const Text('Return'),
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
    final title = screen == 0 ? 'Catalogue' : 'Active Loans';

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
      body: screen == 0 ? buildCatalogue() : buildLoans(),
    );
  }

  String formatDueTime(DateTime dt) {
    final formats = MaterialLocalizations.of(context);
    final date = formats.formatMediumDate(dt);
    final time = formats.formatTimeOfDay(TimeOfDay.fromDateTime(dt));

    return '$date at $time';
  }
}