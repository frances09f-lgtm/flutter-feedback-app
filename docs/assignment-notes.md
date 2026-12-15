# Feedback app - design notes

Written for the RemoteWard Care Flutter internship assignment: design choices, the problems hit while
building, and what I would change with more time.

## Design choices

**BLoC over a single change-notifier.** The app has three moving parts with different lifetimes: the signed-in
owner, a form draft that survives across three screens, and a dashboard list that reloads and exports. Keeping
them in three blocs (`auth`, `feedback_form`, `owner`) means the form draft lives in one immutable state object
that each step reads and writes through events, and a submit that fails leaves the draft intact instead of
throwing the user back to an empty form.

**sqflite over drift.** The schema is two tables and a foreign key. sqflite keeps the dependency small, the SQL
readable in one file, and the DAO easy to test with `sqflite_common_ffi` on the host machine - the same DAO runs
in tests and on the phone. Drift would earn its place once the schema starts migrating often.

**Repository owns the side effects.** `FeedbackRepository.submit` copies attachments into Downloads first, then
writes the entry and its media rows in one SQLite transaction. If a copy fails, nothing is written, so the
dashboard never shows a report whose media links point at nothing.

**MediaStore through a small platform channel.** `media_store_plus` and friends come and go; the requirement is
specific ("Downloads through scoped storage or MediaStore"), so `MediaStoreBridge.kt` implements it directly:
`IS_PENDING` while writing, publish afterwards, return the `content://` URI that goes into the database. Android
10 and up needs no storage permission that way, and the pre-10 fallback is a plain public Downloads write.

**One committed keystore.** Debug and release both sign with the same key so the Firebase SHA-1 registration
stays valid across machines and CI, and an APK built on CI installs over one built locally. The passwords are in
the README on purpose; for a store release this moves to CI secrets.

**Two doors to the same owner gate.** Google sign-in through Firebase is the brief's requirement, but a build
that cannot be configured is a build nobody can review. So the owner gate has a second door: a device owner
(name, email, passcode) stored as a salted SHA-256 hash in SQLite, which unlocks the dashboard and the export the
same way. The Google button appears and takes over the moment `google-services.json` is present.

**Firebase optional at build time.** The google-services plugin is applied only when `google-services.json`
exists. That lets the project compile, test and be reviewed before a Firebase project is attached, and the login
screen says plainly that sign-in is not configured instead of faking a session that looks real.

## Problems hit and how they were handled

- **Scoped storage.** Writing straight to `/storage/emulated/0/Download` throws on Android 10+. Moved to
  MediaStore with `IS_PENDING`, and kept the legacy path behind a `Build.VERSION.SDK_INT` check.
- **Biometric prompt needs a fragment.** `local_auth` will not run from a plain `FlutterActivity`; `MainActivity`
  extends `FlutterFragmentActivity`. Device credential fallback (`biometricOnly: false`) keeps the export usable
  on phones with no fingerprint enrolled.
- **CSV escaping.** Descriptions contain commas and quotes; a hand-written RFC 4180 encoder with tests beats
  shipping malformed rows to a recruiter.
- **Signature stability.** Flutter's generated `.gitignore` excludes `*.jks`, so the first CI build failed at
  `validateSigningDebug` - the keystore was never committed. Fixed by committing it explicitly.
- **GitHub artifact storage.** The account's Actions artifact quota is full, so `upload-artifact` failed the job
  even though the build succeeded. The workflow now publishes the APK to a download link and treats the artifact
  upload as best effort.

## What I would improve with more time

- Add a timestamp column to the CSV (left out to match the four fields the brief names exactly) and a toggle for it.
- Queue MediaStore writes with retry, so a submit survives a storage hiccup mid-way.
- In-app playback for attached videos instead of a static tile.
- Move the keystore and the Firebase config into CI secrets, and add a signed release workflow.
- Pagination and search on the dashboard once there are thousands of reports.
- Golden tests for the three steps plus a small-phone screenshot check in CI.
