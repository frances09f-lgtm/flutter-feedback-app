import 'package:get_it/get_it.dart';

import '../../data/local/app_database.dart';
import '../../data/local/device_owner_store.dart';
import '../../data/local/feedback_dao.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/biometric_service.dart';
import '../../data/services/export_service.dart';
import '../../data/services/media_picker_service.dart';
import '../../data/services/media_store_service.dart';

final GetIt locator = GetIt.instance;

/// Wires the object graph once at startup. Tests can call this with fakes.
Future<void> configureDependencies({
  AppDatabase? database,
  AuthService? authService,
  MediaStoreService? mediaStore,
  BiometricService? biometrics,
  MediaPickerService? mediaPicker,
}) async {
  if (locator.isRegistered<AppDatabase>()) {
    await locator.reset();
  }

  final AppDatabase appDatabase = database ?? AppDatabase();
  locator.registerLazySingleton<DeviceOwnerStore>(() => DeviceOwnerStore(appDatabase));
  final AuthService auth =
      authService ?? AuthService(ownerStore: locator<DeviceOwnerStore>());
  final MediaStoreService store = mediaStore ?? MediaStoreService();

  locator.registerSingleton<AppDatabase>(appDatabase);
  locator.registerLazySingleton<FeedbackDao>(() => FeedbackDao(appDatabase));
  locator.registerLazySingleton<FeedbackRepository>(
    () => FeedbackRepository(dao: locator<FeedbackDao>(), mediaStore: store),
  );
  await auth.initialize();
  locator.registerSingleton<AuthService>(auth);
  locator.registerLazySingleton<MediaStoreService>(() => store);
  locator.registerLazySingleton<BiometricService>(() => biometrics ?? BiometricService());
  locator.registerLazySingleton<MediaPickerService>(() => mediaPicker ?? MediaPickerService());
  locator.registerLazySingleton<ExportService>(
    () => ExportService(mediaStore: locator<MediaStoreService>()),
  );
}
