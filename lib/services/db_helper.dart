import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import '../models/models.dart';

class DBHelper {
  static final DBHelper instance = DBHelper._init();
  static Database? _database;

  @visibleForTesting
  String databaseName = 'cash_memo.db';

  DBHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB(databaseName);
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return await databaseFactory.openDatabase(
        filePath,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: _createDB,
          onUpgrade: _onUpgrade,
          onConfigure: _onConfigure,
        ),
      );
    }
    
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  Future _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE bills ADD COLUMN payment_by TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE settings (
          key TEXT PRIMARY KEY,
          value TEXT
        )
      ''');
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE bills ADD COLUMN remarks TEXT');
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE parties (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        total_udhar REAL NOT NULL,
        total_cash REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE bills (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        party_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        date TEXT NOT NULL,
        total_amount REAL NOT NULL,
        payment_by TEXT,
        remarks TEXT,
        FOREIGN KEY (party_id) REFERENCES parties (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE bill_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bill_id INTEGER NOT NULL,
        qty REAL NOT NULL,
        particular TEXT NOT NULL,
        rate REAL NOT NULL,
        amount REAL NOT NULL,
        FOREIGN KEY (bill_id) REFERENCES bills (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');
  }

  Future<Party> createParty(Party party) async {
    final db = await instance.database;
    final id = await db.insert('parties', party.toMap());
    return Party(
      id: id,
      name: party.name,
      totalUdhar: party.totalUdhar,
      totalCash: party.totalCash,
    );
  }

  Future<Party?> getPartyByName(String name) async {
    final db = await instance.database;
    final maps = await db.query(
      'parties',
      columns: ['id', 'name', 'total_udhar', 'total_cash'],
      where: 'name = ?',
      whereArgs: [name],
    );

    if (maps.isNotEmpty) {
      return Party.fromMap(maps.first);
    } else {
      return null;
    }
  }

  Future<Party?> getPartyById(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'parties',
      columns: ['id', 'name', 'total_udhar', 'total_cash'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Party.fromMap(maps.first);
    } else {
      return null;
    }
  }

  Future<List<Party>> getAllParties() async {
    final db = await instance.database;
    final result = await db.query('parties', orderBy: 'name ASC');
    return result.map((json) => Party.fromMap(json)).toList();
  }

  Future<int> updateParty(Party party) async {
    final db = await instance.database;
    return db.update(
      'parties',
      party.toMap(),
      where: 'id = ?',
      whereArgs: [party.id],
    );
  }

  Future<void> deleteParty(int partyId) async {
    final db = await instance.database;
    await db.delete('parties', where: 'id = ?', whereArgs: [partyId]);
  }

  Future<Bill> createBill(Bill bill, List<BillItem> items) async {
    final db = await instance.database;
    final billId = await db.insert('bills', bill.toMap());
    
    for (var item in items) {
      final itemMap = item.toMap();
      itemMap['bill_id'] = billId;
      await db.insert('bill_items', itemMap);
    }
    
    // Update party totals
    final partyMap = await db.query('parties', where: 'id = ?', whereArgs: [bill.partyId]);
    if (partyMap.isNotEmpty) {
      final party = Party.fromMap(partyMap.first);
      double newUdhar = party.totalUdhar;
      double newCash = party.totalCash;
      if (bill.type == 'Udhar') {
        newUdhar += bill.totalAmount;
      } else {
        newCash += bill.totalAmount;
      }
      final updatedParty = Party(
        id: party.id,
        name: party.name,
        totalUdhar: newUdhar,
        totalCash: newCash,
      );
      await updateParty(updatedParty);
    }

    return Bill(
      id: billId,
      partyId: bill.partyId,
      type: bill.type,
      date: bill.date,
      totalAmount: bill.totalAmount,
      paymentBy: bill.paymentBy,
      remarks: bill.remarks,
    );
  }

  Future<void> deleteBill(int billId) async {
    final db = await instance.database;
    
    // Fetch bill to know its amount and party
    final billMap = await db.query('bills', where: 'id = ?', whereArgs: [billId]);
    if (billMap.isEmpty) return;
    
    final bill = Bill.fromMap(billMap.first);
    
    // Update party totals to revert this bill
    final partyMap = await db.query('parties', where: 'id = ?', whereArgs: [bill.partyId]);
    if (partyMap.isNotEmpty) {
      final party = Party.fromMap(partyMap.first);
      double newUdhar = party.totalUdhar;
      double newCash = party.totalCash;
      if (bill.type == 'Udhar') {
        newUdhar -= bill.totalAmount;
      } else {
        newCash -= bill.totalAmount;
      }
      final updatedParty = Party(
        id: party.id,
        name: party.name,
        totalUdhar: newUdhar,
        totalCash: newCash,
      );
      await updateParty(updatedParty);
    }
    
    // Delete the bill (items will delete due to CASCADE)
    await db.delete('bills', where: 'id = ?', whereArgs: [billId]);
  }

  Future<void> updateBillWithItems(Bill newBill, List<BillItem> newItems) async {
    final db = await instance.database;
    
    // Fetch old bill
    final oldBillMap = await db.query('bills', where: 'id = ?', whereArgs: [newBill.id]);
    if (oldBillMap.isEmpty) return;
    final oldBill = Bill.fromMap(oldBillMap.first);

    // 1. Revert old bill amount from the old party
    final oldPartyMap = await db.query('parties', where: 'id = ?', whereArgs: [oldBill.partyId]);
    if (oldPartyMap.isNotEmpty) {
      final oldParty = Party.fromMap(oldPartyMap.first);
      double oldPartyUdhar = oldParty.totalUdhar;
      double oldPartyCash = oldParty.totalCash;
      
      if (oldBill.type == 'Udhar') {
        oldPartyUdhar -= oldBill.totalAmount;
      } else {
        oldPartyCash -= oldBill.totalAmount;
      }
      
      await updateParty(Party(
        id: oldParty.id,
        name: oldParty.name,
        totalUdhar: oldPartyUdhar,
        totalCash: oldPartyCash,
      ));
    }

    // 2. Apply new bill amount to the new party
    final newPartyMap = await db.query('parties', where: 'id = ?', whereArgs: [newBill.partyId]);
    if (newPartyMap.isNotEmpty) {
      final newParty = Party.fromMap(newPartyMap.first);
      double newPartyUdhar = newParty.totalUdhar;
      double newPartyCash = newParty.totalCash;
      
      if (newBill.type == 'Udhar') {
        newPartyUdhar += newBill.totalAmount;
      } else {
        newPartyCash += newBill.totalAmount;
      }
      
      await updateParty(Party(
        id: newParty.id,
        name: newParty.name,
        totalUdhar: newPartyUdhar,
        totalCash: newPartyCash,
      ));
    }

    // Update bill
    await db.update('bills', newBill.toMap(), where: 'id = ?', whereArgs: [newBill.id]);

    // Delete old items and insert new ones
    await db.delete('bill_items', where: 'bill_id = ?', whereArgs: [newBill.id]);
    for (var item in newItems) {
      final itemMap = item.toMap();
      itemMap['bill_id'] = newBill.id;
      itemMap.remove('id'); // Remove id so SQLite generates a new one
      await db.insert('bill_items', itemMap);
    }
  }

  Future<List<Bill>> getBillsForParty(int partyId) async {
    final db = await instance.database;
    final result = await db.query(
      'bills',
      where: 'party_id = ?',
      whereArgs: [partyId],
      orderBy: 'date DESC',
    );
    return result.map((json) => Bill.fromMap(json)).toList();
  }

  Future<List<BillItem>> getItemsForBill(int billId) async {
    final db = await instance.database;
    final result = await db.query(
      'bill_items',
      where: 'bill_id = ?',
      whereArgs: [billId],
    );
    return result.map((json) => BillItem.fromMap(json)).toList();
  }
  
  Future<String> getDatabasePathStr() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'cash_memo.db');
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await instance.database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSetting(String key) async {
    final db = await instance.database;
    final maps = await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
    );

    if (maps.isNotEmpty) {
      return maps.first['value'] as String?;
    }
    return null;
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
