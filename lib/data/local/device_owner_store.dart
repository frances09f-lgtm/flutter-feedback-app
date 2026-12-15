import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

/// The device owner registered on this phone: name, email and a salted
/// passcode hash. One row only.
class DeviceOwnerRecord {
  const DeviceOwnerRecord({
    required this.name,
    required this.email,
    required this.passcodeHash,
    required this.salt,
  });

  final String name;
  final String email;
  final String passcodeHash;
  final String salt;

  Map<String, Object?> toRow() => <String, Object?>{
        'id': 1,
        'name': name,
        'email': email,
        'passcode_hash': passcodeHash,
        'salt': salt,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      };

  factory DeviceOwnerRecord.fromRow(Map<String, Object?> row) => DeviceOwnerRecord(
        name: row['name'] as String? ?? '',
        email: row['email'] as String? ?? '',
        passcodeHash: row['passcode_hash'] as String? ?? '',
        salt: row['salt'] as String? ?? '',
      );
}

class DeviceOwnerStore {
  DeviceOwnerStore(this._database);

  final AppDatabase _database;

  Future<DeviceOwnerRecord?> read() async {
    final Database db = await _database.database;
    final List<Map<String, Object?>> rows = await db.query('device_owner', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;
    return DeviceOwnerRecord.fromRow(rows.first);
  }

  Future<void> save(DeviceOwnerRecord record) async {
    final Database db = await _database.database;
    await db.insert('device_owner', record.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clear() async {
    final Database db = await _database.database;
    await db.delete('device_owner');
  }
}
