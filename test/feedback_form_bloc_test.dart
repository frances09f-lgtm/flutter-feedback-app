import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/data/local/app_database.dart';
import 'package:remoteward_feedback/data/local/feedback_dao.dart';
import 'package:remoteward_feedback/data/models/feedback_entry.dart';
import 'package:remoteward_feedback/data/models/picked_media.dart';
import 'package:remoteward_feedback/data/repositories/feedback_repository.dart';
import 'package:remoteward_feedback/data/services/media_store_service.dart';
import 'package:remoteward_feedback/logic/feedback_form/feedback_form_bloc.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeMediaStore extends MediaStoreService {
  _FakeMediaStore() : super(channel: const MethodChannel('test/none'));

  int calls = 0;

  @override
  Future<StoredFile> saveFile({
    required String sourcePath,
    required String displayName,
    required String mimeType,
  }) async {
    calls++;
    return StoredFile(
      uri: 'content://media/external/downloads/$calls',
      displayName: displayName,
      sizeBytes: 128,
    );
  }
}

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late _FakeMediaStore mediaStore;
  late FeedbackFormBloc bloc;

  setUp(() {
    database = AppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    mediaStore = _FakeMediaStore();
    bloc = FeedbackFormBloc(
      repository: FeedbackRepository(dao: FeedbackDao(database), mediaStore: mediaStore),
    );
  });

  tearDown(() async {
    await bloc.close();
    await database.close();
  });

  Future<void> waitFor(FeedbackFormBloc target, bool Function(FeedbackFormState) predicate) async {
    for (int i = 0; i < 150; i++) {
      if (predicate(target.state)) return;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    fail('Timed out waiting for the bloc state. Last error: ${target.state.error}');
  }

  Future<void> fillDetails(FeedbackFormBloc target) async {
    target.add(const FormDetailsSubmitted(
      name: 'Alex Rivera',
      email: 'alex@example.com',
      contact: '+1 202 555 0143',
    ));
    await Future<void>.delayed(Duration.zero);
  }

  test('starts on the details step', () {
    expect(bloc.state.step, FormStep.details);
  });

  test('rejects a bad email and stays on details', () async {
    bloc.add(const FormDetailsSubmitted(name: 'Alex Rivera', email: 'nope', contact: '+1 202 555 0143'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.step, FormStep.details);
    expect(bloc.state.error, isNotNull);
  });

  test('walks details -> description -> media', () async {
    await fillDetails(bloc);
    expect(bloc.state.step, FormStep.description);

    bloc.add(const FormDescriptionSubmitted('Export closes the app after the prompt.'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.step, FormStep.media);
    expect(bloc.state.draft.email, 'alex@example.com');
  });

  test('back walks the steps backwards', () async {
    await fillDetails(bloc);
    bloc.add(const FormBackRequested());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.step, FormStep.details);
  });

  test('submit stores the entry and its media then shows the thank you step', () async {
    await fillDetails(bloc);
    bloc.add(const FormDescriptionSubmitted('Export closes the app after the prompt.'));
    await Future<void>.delayed(Duration.zero);
    bloc.add(FormMediaAdded(PickedMedia(
      path: '/tmp/shot.png',
      displayName: 'shot.png',
      mimeType: 'image/png',
      sizeBytes: 128,
    )));
    await Future<void>.delayed(Duration.zero);

    bloc.add(const FormSubmitRequested(ownerEmail: 'owner@example.com'));
    await waitFor(bloc, (FeedbackFormState state) => state.step == FormStep.thankYou);

    expect(bloc.state.step, FormStep.thankYou);
    expect(bloc.state.submittedId, isNotNull);
    expect(mediaStore.calls, 1);

    final List<FeedbackEntry> entries = await FeedbackDao(database).all();
    expect(entries, hasLength(1));
    expect(entries.single.ownerEmail, 'owner@example.com');
    expect(entries.single.media, hasLength(1));
  });

  test('reset clears the draft for the next report', () async {
    await fillDetails(bloc);
    bloc.add(const FormReset());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.step, FormStep.details);
    expect(bloc.state.draft.name, isEmpty);
  });

  test('caps attachments at five files', () async {
    for (int i = 0; i < 7; i++) {
      bloc.add(FormMediaAdded(PickedMedia(
        path: '/tmp/$i.png',
        displayName: '$i.png',
        mimeType: 'image/png',
        sizeBytes: 1,
      )));
      await Future<void>.delayed(Duration.zero);
    }
    expect(bloc.state.media, hasLength(FeedbackFormBloc.maxAttachments));
  });
}
