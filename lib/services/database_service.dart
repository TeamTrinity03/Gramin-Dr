import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/patient_model.dart';

class DatabaseService {
  static const String tablePatients = 'patients';
  static const String dbName = 'gramin_vaidya.db';
  static const int dbVersion = 1;

  DatabaseService._privateConstructor();
  static final DatabaseService instance = DatabaseService._privateConstructor();
  static Database? _database;

  Future<Database?> get database async {
    _database ??= await _initDB();
    return _database;
  }

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), dbName);
    return await openDatabase(
      path,
      version: dbVersion,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tablePatients(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        age INTEGER,
        disease_type TEXT,
        result TEXT,
        date TEXT,
        language TEXT
      )
    ''');
  }

  Future<int> insertPatient(PatientRecord patient) async {
    final db = await instance.database;
    return await db!.insert(tablePatients, patient.toMap());
  }

  Future<List<PatientRecord>> getAllPatients() async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db!.query(tablePatients);
    return List.generate(maps.length, (i) => PatientRecord.fromMap(maps[i]));
  }

  Future<int> deletePatient(int id) async {
    final db = await instance.database;
    return await db!.delete(tablePatients, where: 'id = ?', whereArgs: [id]);
  }
}
