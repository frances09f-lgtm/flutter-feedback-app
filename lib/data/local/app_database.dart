import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Owns the sqflite connection and the schema. A factory can be injected so the
/// tests can run against an in-memory database.
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, this.path})
      : _factory = factory ?? databaseFactory;

  static const int schemaVersion = 2;
  static const String fileName = 'feedback.db';

  final DatabaseFactory _factory;

  /// Overrides the database location; the tests pass an in-memory path.
  final String? path;
  Database? _database;

  Future<Database> get database async {
    final Database? open = _database;
    if (open != null && open.isOpen) return open;
    final Database created = await _open();
    _database = created;
    return created;
  }

  Future<Database> _open() async {
    final String location = path ?? p.join(await _factory.getDatabasesPath(), fileName);
    return _factory.openDatabase(
      location,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (Database db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE feedback (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_email TEXT NOT NULL,
        submitter_name TEXT NOT NULL,
        submitter_email TEXT NOT NULL,
        submitter_contact TEXT NOT NULL,
        description TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE media (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        feedback_id INTEGER NOT NULL REFERENCES feedback(id) ON DELETE CASCADE,
        display_name TEXT NOT NULL,
        mime_type TEXT NOT NULL,
        uri TEXT NOT NULL,
        size_bytes INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_feedback_created ON feedback(created_at DESC)');
    await db.execute('CREATE INDEX idx_media_feedback ON media(feedback_id)');
    await _createDeviceOwner(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createDeviceOwner(db);
    }
  }

  /// The owner registered on this phone, with a salted passcode hash.
  Future<void> _createDeviceOwner(Database db) async {
    await db.execute('''
      CREATE TABLE device_owner (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        passcode_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    final Database? open = _database;
    _database = null;
    if (open != null && open.isOpen) {
      await open.close();
    }
  }
}
