import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/core/utils/passcode.dart';
import 'package:remoteward_feedback/data/local/app_database.dart';
import 'package:remoteward_feedback/data/local/device_owner_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late DeviceOwnerStore store;

  setUp(() {
    database = AppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    store = DeviceOwnerStore(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('starts empty', () async {
    expect(await store.read(), isNull);
  });

  test('saves one owner and replaces it on rewrite', () async {
    final String salt = Passcode.newSalt();
    await store.save(DeviceOwnerRecord(
      name: 'Alex Rivera',
      email: 'alex@example.com',
      passcodeHash: Passcode.hash('4321', salt),
      salt: salt,
    ));
    final DeviceOwnerRecord? record = await store.read();
    expect(record, isNotNull);
    expect(record!.email, 'alex@example.com');
    expect(Passcode.matches(passcode: '4321', salt: record.salt, hash: record.passcodeHash), isTrue);

    await store.save(DeviceOwnerRecord(
      name: 'Someone Else',
      email: 'other@example.com',
      passcodeHash: Passcode.hash('1111', Passcode.newSalt()),
      salt: 'x',
    ));
    expect((await store.read())!.email, 'other@example.com');
  });
}
