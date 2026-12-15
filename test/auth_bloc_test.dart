import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/data/local/app_database.dart';
import 'package:remoteward_feedback/data/local/device_owner_store.dart';
import 'package:remoteward_feedback/data/services/auth_service.dart';
import 'package:remoteward_feedback/logic/auth/auth_bloc.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late AppDatabase database;
  late AuthService auth;
  late AuthBloc bloc;

  setUp(() async {
    database = AppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    auth = AuthService(ownerStore: DeviceOwnerStore(database));
    bloc = AuthBloc(auth)..add(const AuthStarted());
    await Future<void>.delayed(const Duration(milliseconds: 20));
  });

  tearDown(() async {
    await bloc.close();
    await database.close();
  });

  Future<void> waitFor(bool Function(AuthState) predicate) async {
    for (int i = 0; i < 150; i++) {
      if (predicate(bloc.state)) return;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    fail('Timed out. Last state: ${bloc.state.status}, error: ${bloc.state.error}');
  }

  test('starts signed out with no owner on the phone', () {
    expect(bloc.state.status, AuthStatus.signedOut);
    expect(bloc.state.hasDeviceOwner, isFalse);
  });

  test('setting up the owner signs in and marks the phone as owned', () async {
    bloc.add(const AuthDeviceOwnerSetupRequested(
      name: 'Alex Rivera',
      email: 'alex@example.com',
      passcode: '4321',
    ));
    await waitFor((AuthState state) => state.status == AuthStatus.signedIn);
    expect(bloc.state.status, AuthStatus.signedIn);
    expect(bloc.state.hasDeviceOwner, isTrue);
    expect(bloc.state.account!.email, 'alex@example.com');
  });

  test('the right passcode unlocks and a wrong one does not', () async {
    bloc.add(const AuthDeviceOwnerSetupRequested(
      name: 'Alex Rivera',
      email: 'alex@example.com',
      passcode: '4321',
    ));
    await waitFor((AuthState state) => state.status == AuthStatus.signedIn);
    bloc.add(const AuthSignOutRequested());
    await waitFor((AuthState state) => state.status == AuthStatus.signedOut);

    bloc.add(const AuthDeviceOwnerUnlockRequested('9999'));
    await waitFor((AuthState state) => state.error != null);
    expect(bloc.state.status, AuthStatus.signedOut);

    bloc.add(const AuthDeviceOwnerUnlockRequested('4321'));
    await waitFor((AuthState state) => state.status == AuthStatus.signedIn);
    expect(bloc.state.account!.isDeviceOwner, isTrue);
  });
}
