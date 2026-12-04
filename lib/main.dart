import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  runApp(const MyApp());
}

// MAIN APP

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Calories Counter By Jawad Jammoul',
      theme: ThemeData(
        primarySwatch: Colors.deepOrange,
      ),
      home: const HomePage(),
    );
  }
}

// DATE FORMAT

String formatDate(String date) {
  final parsedDate = DateTime.parse(date);

  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  return '${months[parsedDate.month - 1]} ${parsedDate.day}, ${parsedDate.year}';
}

// HOME PAGE

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> days = [];

  @override
  void initState() {
    super.initState();
    loadDays();
  }

  // LOAD DAYS

  Future<void> loadDays() async {
    final data = await DatabaseHelper.instance.getDays();

    if (!mounted) return;

    setState(() {
      days = data;
    });
  }

  // CREATE NEW DAY

  Future<void> addNewDay() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selectedDate == null) return;

    final date =
        '${selectedDate.year.toString().padLeft(4, '0')}-'
        '${selectedDate.month.toString().padLeft(2, '0')}-'
        '${selectedDate.day.toString().padLeft(2, '0')}';

    try {
      final dayId = await DatabaseHelper.instance.insertDay(date);

      if (!mounted) return;

      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DailyCaloriesPage(
            dayId: dayId,
            date: date,
          ),
        ),
      );

      if (result == true) {
        loadDays();
      } else {
        loadDays();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  // OPEN EXISTING DAY

  Future<void> openDay(Map<String, dynamic> day) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DailyCaloriesPage(
          dayId: day['id'],
          date: day['date'],
        ),
      ),
    );

    if (result == true) {
      loadDays();
    }
  }

  // DELETE DAY

  Future<void> deleteDay(int dayId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Day'),
          content: const Text(
            'Are you sure you want to delete this day?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text(
                'Yes',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await DatabaseHelper.instance.deleteDay(dayId);
      await loadDays();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        title: const Text(
          'Calories Counter By Jawad Jammoul',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.black.withOpacity(0.35),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: addNewDay,
            icon: const Icon(
              Icons.add,
              color: Colors.white,
              size: 30,
            ),
          ),
        ],
      ),

      body: Container(
        width: double.infinity,
        height: double.infinity,

        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/cal_Image.jpeg'),
            fit: BoxFit.cover,
          ),
        ),

        child: SafeArea(
          child: days.isEmpty
              ? const Center(
                  child: Text(
                    'List is empty',
                    style: TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(
                    top: 15,
                    bottom: 20,
                  ),
                  itemCount: days.length,
                  itemBuilder: (context, index) {
                    return Card(
                      color: Colors.white.withOpacity(0.9),
                      margin: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 7,
                      ),

                      child: ListTile(
                        title: Text(
                          formatDate(days[index]['date']),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () {
                                deleteDay(days[index]['id']);
                              },
                              icon: const Icon(
                                Icons.delete,
                                color: Colors.red,
                              ),
                            ),

                            const Icon(
                              Icons.arrow_forward_ios,
                              size: 18,
                            ),
                          ],
                        ),

                        onTap: () {
                          openDay(days[index]);
                        },
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

// DAILY CALORIES PAGE

class DailyCaloriesPage extends StatefulWidget {
  final int dayId;
  final String date;

  const DailyCaloriesPage({
    super.key,
    required this.dayId,
    required this.date,
  });

  @override
  State<DailyCaloriesPage> createState() =>
      _DailyCaloriesPageState();
}

class _DailyCaloriesPageState extends State<DailyCaloriesPage> {
  final itemController = TextEditingController();
  final caloriesController = TextEditingController();

  List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    loadItems();
  }

  // LOAD ITEMS

  Future<void> loadItems() async {
    final data = await DatabaseHelper.instance.getItems(
      widget.dayId,
    );

    if (!mounted) return;

    setState(() {
      items = data;
    });
  }

  // ADD ITEM

  Future<void> addItem() async {
    final item = itemController.text.trim();
    final calories = int.tryParse(
      caloriesController.text.trim(),
    );

    if (item.isEmpty || calories == null || calories < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid item and calories'),
        ),
      );
      return;
    }

    try {
      await DatabaseHelper.instance.insertItem(
        widget.dayId,
        item,
        calories,
      );

      itemController.clear();
      caloriesController.clear();

      await loadItems();

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  // DELETE LAST ITEM

  Future<void> deleteLastItem() async {
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('There are no items to delete'),
        ),
      );
      return;
    }

    await DatabaseHelper.instance.deleteLastItem(
      widget.dayId,
    );

    await loadItems();
  }

  // CALCULATE TOTAL

  int get totalCalories {
    return items.fold<int>(
      0,
      (total, item) => total + (item['calories'] as int),
    );
  }

  @override
  void dispose() {
    itemController.dispose();
    caloriesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        title: const Text(
          'Daily Calories',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.black.withOpacity(0.35),
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),

      body: Container(
        width: double.infinity,
        height: double.infinity,

        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/cal_Image.jpeg'),
            fit: BoxFit.cover,
          ),
        ),

        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(15),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                // DATE

                Center(
                  child: Text(
                    formatDate(widget.date),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // INPUT FIELDS

                Row(
                  children: [

                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Item',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),

                          const SizedBox(height: 7),

                          TextField(
                            controller: itemController,
                            decoration: const InputDecoration(
                              hintText: 'Item name',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Calories',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),

                          const SizedBox(height: 7),

                          TextField(
                            controller: caloriesController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              hintText: 'Calories',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  ],
                ),

                const SizedBox(height: 15),

                // ADD BUTTON

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: addItem,
                    child: const Text('Add'),
                  ),
                ),

                const SizedBox(height: 25),

                // TABLE

                Container(
                  width: double.infinity,
                  color: Colors.white.withOpacity(0.93),

                  child: items.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              'No items added yet',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,

                          child: DataTable(
                            columns: const [
                              DataColumn(
                                label: Text(
                                  'Item',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              DataColumn(
                                label: Text(
                                  'Calories',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],

                            rows: items.map((item) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text(item['item']),
                                  ),

                                  DataCell(
                                    Text(
                                      item['calories'].toString(),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                ),

                const SizedBox(height: 15),

                // DELETE BUTTON

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: deleteLastItem,
                    icon: const Icon(Icons.delete),
                    label: const Text('Delete Last Item'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // TOTAL CALORIES

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.93),
                    borderRadius: BorderRadius.circular(10),
                  ),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [

                      const Flexible(
                        child: Text(
                          'Total Calories: ',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      Text(
                        totalCalories.toString(),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange,
                        ),
                      ),

                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // SAVE BUTTON

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context, true);
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(15),
                    ),
                    child: const Text(
                      'Save',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                ),

              ],
            ),
          ),
        ),
      ),
    );
  }
}