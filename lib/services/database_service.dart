import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/clothing_item.dart';

/// ──────────────────────────────────────────────
/// DatabaseService — SQLite CRUD for the wardrobe
/// ──────────────────────────────────────────────
/// Manages the `clothing_items` table. Each row is
/// one piece of clothing the user owns.
/// CS 125 component: INDEXED ITEMS (storage layer)
/// ──────────────────────────────────────────────

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'outfit_recommender.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE clothing_items (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            name        TEXT    NOT NULL,
            type        TEXT    NOT NULL,
            color       TEXT    NOT NULL,
            formality   INTEGER DEFAULT 3,
            season      TEXT    DEFAULT 'all',
            image_url   TEXT,
            last_worn   TEXT
          )
        ''');

        // ── Seed data so the demo isn't empty ──
        await _insertSeedData(db);
      },
    );
  }

  // ────────────────── CRUD ──────────────────

  /// Insert a new clothing item; returns its id.
  Future<int> insertItem(ClothingItem item) async {
    final db = await database;
    return db.insert('clothing_items', item.toMap());
  }

  /// Get every item in the wardrobe.
  Future<List<ClothingItem>> getAllItems() async {
    final db = await database;
    final rows = await db.query('clothing_items', orderBy: 'type, name');
    return rows.map((r) => ClothingItem.fromMap(r)).toList();
  }

  /// Get items filtered by type (e.g. 'top', 'bottom').
  Future<List<ClothingItem>> getItemsByType(String type) async {
    final db = await database;
    final rows = await db.query(
      'clothing_items',
      where: 'type = ?',
      whereArgs: [type],
    );
    return rows.map((r) => ClothingItem.fromMap(r)).toList();
  }

  /// Update an existing item.
  Future<int> updateItem(ClothingItem item) async {
    final db = await database;
    return db.update(
      'clothing_items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// Delete an item by id.
  Future<int> deleteItem(int id) async {
    final db = await database;
    return db.delete('clothing_items', where: 'id = ?', whereArgs: [id]);
  }

  /// Mark an item as worn today.
  Future<void> markWorn(int id) async {
    final db = await database;
    await db.update(
      'clothing_items',
      {'last_worn': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ────────────────── Seed Data ──────────────────

  Future<void> _insertSeedData(Database db) async {
    final seeds = [
      // Tops
      {'name': 'White Oxford Shirt', 'type': 'top', 'color': 'white', 'formality': 4, 'season': 'all'},
      {'name': 'Navy Polo', 'type': 'top', 'color': 'blue', 'formality': 3, 'season': 'all'},
      {'name': 'Gray Hoodie', 'type': 'top', 'color': 'gray', 'formality': 1, 'season': 'fall'},
      {'name': 'Black T-Shirt', 'type': 'top', 'color': 'black', 'formality': 1, 'season': 'summer'},
      {'name': 'Striped Sweater', 'type': 'top', 'color': 'blue', 'formality': 3, 'season': 'winter'},
      // Bottoms
      {'name': 'Dark Jeans', 'type': 'bottom', 'color': 'blue', 'formality': 3, 'season': 'all'},
      {'name': 'Khaki Chinos', 'type': 'bottom', 'color': 'beige', 'formality': 4, 'season': 'all'},
      {'name': 'Black Joggers', 'type': 'bottom', 'color': 'black', 'formality': 1, 'season': 'all'},
      {'name': 'Cargo Shorts', 'type': 'bottom', 'color': 'green', 'formality': 1, 'season': 'summer'},
      // Jackets
      {'name': 'Denim Jacket', 'type': 'jacket', 'color': 'blue', 'formality': 2, 'season': 'spring'},
      {'name': 'Black Blazer', 'type': 'jacket', 'color': 'black', 'formality': 5, 'season': 'all'},
      {'name': 'Puffer Coat', 'type': 'jacket', 'color': 'black', 'formality': 2, 'season': 'winter'},
      {'name': 'Rain Shell', 'type': 'jacket', 'color': 'yellow', 'formality': 1, 'season': 'spring'},
      // Shoes
      {'name': 'White Sneakers', 'type': 'shoes', 'color': 'white', 'formality': 2, 'season': 'all'},
      {'name': 'Brown Loafers', 'type': 'shoes', 'color': 'brown', 'formality': 4, 'season': 'all'},
      {'name': 'Running Shoes', 'type': 'shoes', 'color': 'gray', 'formality': 1, 'season': 'all'},
      {'name': 'Chelsea Boots', 'type': 'shoes', 'color': 'black', 'formality': 4, 'season': 'winter'},
    ];

    for (final seed in seeds) {
      await db.insert('clothing_items', seed);
    }
  }
}
