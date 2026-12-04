import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  // DATABASE CONNECTION

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();

    return _database!;
  }

  // INITIALIZE DATABASE

  Future<Database> _initDatabase() async {
    String path = join(
      await getDatabasesPath(),
      'calories_counter.db',
    );

    return await openDatabase(
      path,
      version: 1,

      onCreate: (db, version) async {

        // DAYS TABLE

        await db.execute('''
          CREATE TABLE days (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL
          )
        ''');

        // ITEMS TABLE

        await db.execute('''
          CREATE TABLE items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            day_id INTEGER NOT NULL,
            item TEXT NOT NULL,
            calories INTEGER NOT NULL,
            FOREIGN KEY (day_id) REFERENCES days (id)
          )
        ''');
      },
    );
  }

  // ADD NEW DAY

  Future<int> insertDay(String date) async {
    final db = await database;

    return await db.insert(
      'days',
      {'date': date},
    );
  }

  // GET ALL DAYS

  Future<List<Map<String, dynamic>>> getDays() async {
    final db = await database;

    return await db.query(
      'days',
      orderBy: 'id DESC',
    );
  }

  // ADD ITEM

  Future<int> insertItem(
    int dayId,
    String item,
    int calories,
  ) async {
    final db = await database;

    return await db.insert(
      'items',
      {
        'day_id': dayId,
        'item': item,
        'calories': calories,
      },
    );
  }

  // GET ITEMS OF ONE DAY

  Future<List<Map<String, dynamic>>> getItems(int dayId) async {
    final db = await database;

    return await db.query(
      'items',
      where: 'day_id = ?',
      whereArgs: [dayId],
      orderBy: 'id ASC',
    );
  }

  // DELETE LAST ITEM

  Future<int> deleteLastItem(int dayId) async {
    final db = await database;

    final items = await db.query(
      'items',
      where: 'day_id = ?',
      whereArgs: [dayId],
      orderBy: 'id DESC',
      limit: 1,
    );

    if (items.isEmpty) return 0;

    return await db.delete(
      'items',
      where: 'id = ?',
      whereArgs: [items.first['id']],
    );
  }

  // DELETE DAY

  Future<int> deleteDay(int id) async {
    final db = await database;

    await db.delete(
      'items',
      where: 'day_id = ?',
      whereArgs: [id],
    );

    return await db.delete(
      'days',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}