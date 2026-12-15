# Feedback - RemoteWard Care internship assignment

A Flutter app that collects structured user feedback (submitter details, a written issue and photo/video
attachments), keeps everything on the device in SQLite, and lets the **device owner** export every report to a
CSV in the Downloads folder after a fingerprint / device-credential check.

Built for the RemoteWard Care "Flutter Development internship" assignment.

## What is in the brief and where it lives

| Requirement | Implementation |
| --- | --- |
| Google Sign-In through Firebase Authentication | `lib/data/services/auth_service.dart` (`google_sign_in` 7.x + `firebase_auth`), login screen in `lib/ui/screens/login_screen.dart`. Turns on automatically when a Firebase config is present; until then the same owner gate is served by a passcode-protected device owner stored on the phone |
| Device-owner-only access | The app is gated on a signed-in account; the dashboard and CSV export sit behind that session and a biometric prompt |
| Submitter details screen (name, email, contact) | Step 1, `_DetailsStep` in `lib/ui/screens/feedback_flow_page.dart` |
| Detailed bug/issue description screen | Step 2, `_DescriptionStep` (2000 character limit, minimum length validation) |
| Media attachment (screenshots / videos) | Step 3, `_MediaStep`, up to 5 files via `image_picker` |
| Thank-you screen that returns to the details form | `_ThankYouStep`, auto-resets the flow after 2.4s |
| Device-owner view listing all feedback + CSV export | `lib/ui/screens/owner_dashboard_page.dart`, `lib/data/services/export_service.dart` |
| CSV fields: Device Owner, User Details, Bug/Issue Description, User Device Media Links | `ExportService.headers` / `buildCsv` |
| Biometric (fingerprint or password) before export | `lib/data/services/biometric_service.dart` (`local_auth`, device credential fallback enabled) |
| BLoC state management | `lib/logic/auth`, `lib/logic/feedback_form`, `lib/logic/owner` (`flutter_bloc`) |
| Local SQL with a dedicated service layer and DI | `sqflite` in `lib/data/local/` (database + DAO + repository), `get_it` in `lib/core/di/service_locator.dart` |
| Media and CSV saved to Downloads through scoped storage | `MediaStoreBridge.kt` (MediaStore on Android 10+, public Downloads fallback below that) behind `lib/data/services/media_store_service.dart` |
| Polished, minimal, animated UI | Custom theme (`lib/core/theme/app_theme.dart`), step progress, entrance animations, `AnimatedSwitcher` between steps |

## Project layout

```
lib/
  core/            theme, validators, CSV encoder, dependency injection
  data/            models, sqflite database + DAO, repository, services
                   (auth, media store, media picker, biometrics, export)
  logic/           BLoCs: auth, feedback form, owner dashboard
  ui/              screens and shared widgets
android/app/src/main/kotlin/com/feedbackdemo/app/
  MainActivity.kt          FlutterFragmentActivity (required by local_auth)
  MediaStoreBridge.kt      MethodChannel that writes into Downloads
test/              27 unit / widget tests
```

Data flow for a submission:

1. `FeedbackFormBloc` collects the draft across the three steps.
2. On submit, `FeedbackRepository` copies each attachment into Downloads through MediaStore and keeps the
   returned `content://` URI.
3. The entry and its media rows are written in one SQLite transaction.
4. The dashboard reads everything back and `ExportService` writes the CSV through the same MediaStore channel.

## Running it

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Built and verified with Flutter 3.50.3 (Dart 3.14), AGP 9.3.1, Kotlin 2.4.20, JDK 17, `minSdk` 24.

CI: `.github/workflows/build-apk.yml` runs analyze, tests and a debug APK build on every push to `main` and
uploads the APK as an artifact.

### Two ways in

The owner gate has two doors and the app picks the right one at runtime:

1. **Google, through Firebase Authentication** - the brief's requirement. Used as soon as `android/app/google-services.json`
   exists in the build; nothing else changes.
2. **Device owner passcode** - first run asks for a name, email and a 4-8 digit passcode, stored as a salted SHA-256
   hash in the `device_owner` table; later runs unlock with it. This keeps the app fully usable, and the owner-only
   dashboard and CSV export genuinely gated, before a Firebase project exists.

### Firebase / Google Sign-In setup

`google-services.json` is **not** committed yet, because it needs the Firebase project owner. The build is wired
so that the `com.google.gms.google-services` plugin is applied automatically as soon as the file exists
(`android/app/build.gradle.kts`), so no code changes are needed. To finish the Google Sign-In step:

1. Create (or open) a Firebase project, add an Android app with package `com.feedbackdemo.app`.
2. Add the SHA-1 of the committed keystore:
   `keytool -list -v -keystore android/app/remoteward-keystore.jks -storepass feedbackdemo -alias feedbackdemo`
   (current SHA-1: `F4:64:31:3E:DD:CA:AE:B8:D3:9D:74:7F:E6:4B:06:27:DB:38:BC:81`)
3. Enable the Google sign-in provider under Authentication > Sign-in method.
4. Download `google-services.json` into `android/app/` and rebuild.

Until then the login screen offers the device owner sign-in described above, and switches to the Google button
once the config file is in place.

### Signing

`android/app/remoteward-keystore.jks` is committed on purpose so debug and release builds from any machine share
one signature (and therefore one Firebase SHA-1 registration). Store/key password and alias: `feedbackdemo`.
For a real store release this key should move to CI secrets and be rotated.

## CSV format

One header row, then one row per report:

```
Device Owner,User Details,Bug/Issue Description,User Device Media Links
owner@example.com,Alex Rivera <alex@example.com> (+1 202 555 0143),"Export closes the app, with a comma inside.",content://media/external/downloads/1; content://media/external/downloads/2
```

Fields are quoted RFC 4180 style when they contain a comma, quote or line break. The file lands in Downloads as
`feedback_export_<yyyyMMdd_HHmmss>.csv`.

## Tests

27 tests, all passing:

- `csv_encoder_test.dart` - RFC 4180 quoting and line endings.
- `validators_test.dart` - name, email, contact and description rules.
- `feedback_dao_test.dart` - real SQLite schema through `sqflite_common_ffi`: insert with media, ordering, count, cascade delete.
- `feedback_form_bloc_test.dart` - the full step machine, validation failures, attachment cap, submit (media saved then rows written), reset.
- `export_service_test.dart` - the four CSV columns and the timestamped file name.
- `widget_test.dart` - button loading state and step indicator.

## Decisions and trade-offs

- **sqflite over drift**: the schema is two tables; sqflite keeps the dependency surface small and the DAO is
  plain SQL that is easy to review. A DAO + repository split keeps SQL out of the UI layer.
- **A hand-written CSV encoder** instead of a package: the format is small and the escaping rules are covered by
  tests, which is less risk than another dependency.
- **MediaStore through a small platform channel** instead of a plugin: it is ~120 lines of Kotlin, works on
  Android 10+ without storage permissions, and keeps full control of the content URIs recorded in the database.
- **Firebase optional at build time**: lets the project compile and be reviewed before a Firebase project exists,
  without a fake login that would misrepresent the auth flow.

## Known limitations

- Google Sign-In needs the Firebase project wiring above before it can be demonstrated.
- Videos are stored and listed, but there is no in-app playback (the tile shows a play icon).
- The CSV has no timestamp column because the brief lists exactly four fields; the dashboard shows the time.
- No pagination on the dashboard; fine for the expected volume, would need paging for thousands of rows.

## With more time

- Add a timestamp column and a settings toggle for it.
- Move the keystore to CI secrets and add a signed release workflow.
- Add drift + a migration path if the schema grows.
- Retry/queue failed MediaStore writes so a submit never loses attachments.
- Golden tests for the three steps and a screenshot test on a small phone.
