# DUTY

DUTY is a playful, offline-first toilet-time tracker for Android. It is built
with Flutter and stores personal information on the device; there is no
registration or backend.

> **Development status:** Phases 1–7 are complete. DUTY stores profiles
> and active/completed sessions in SQLite, uses timestamp-derived timer
> calculations, saves STOP results transactionally, prompts users to resume or
> discard an interrupted timer, and provides daily/weekly/monthly/custom
> history with statistics, an offline randomized Fun Facts deck, and an
> optional Android floating timer. Flutter layout tests cover compact and wide
> viewports. The Android release APK compiles and the floating timer's
> permission/synchronization flows are covered by tests; system overlay
> behavior still needs validation on a physical Android device or emulator.

## Prerequisites

- Flutter 3.32.7 or a compatible newer stable release
- Dart 3.8.1 or compatible with the selected Flutter release
- Android Studio with Android SDK and a JDK
- Android SDK licenses accepted (`flutter doctor --android-licenses`)
- Visual Studio Code with the Flutter and Dart extensions

## Open in VS Code

Open this repository folder in VS Code, install the Flutter and Dart extensions,
then select an Android emulator or connect an Android device with USB debugging
enabled.

## Run

From the repository root:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

For a physical Android device, enable Developer options and USB debugging,
connect the device, and choose it from VS Code's device selector or run
`flutter devices` followed by `flutter run -d <device-id>`.

## Build an Android APK

```sh
flutter build apk --release
```

The APK is written to
`build/app/outputs/flutter-apk/app-release.apk`.

## Floating timer

On Android, open **Settings** in DUTY and enable **Floating timer**. The first
use asks you to grant **Display over other apps** access in Android Settings;
return to DUTY after granting it. The timer can then be moved around the screen,
tapped to expand its controls, and stopped from either the overlay or the
foreground notification. Stopping from either control saves the active session
locally. If overlay access is denied, the regular in-app timer remains
available. Floating overlays are not supported on other platforms.

Android may require notification permission for the foreground notification
to appear in the notification drawer. The overlay's STOP control remains
available while the overlay is visible.

The automated widget tests also check compact (320 × 640) and wide
(1200 × 800) layouts. These checks do not replace device testing of Android
permissions, overlay placement, or notification behavior.

## Project structure

```text
lib/
  app.dart
  data/
  main.dart
  models/
  services/
  screens/
  state/
  theme/
  widgets/
android/
test/
```

SQLite is configured locally with `users`, `sessions`, `active_sessions`, and
`app_settings` tables. Profile deletion cascades to associated sessions and
active timers. Timer start, stop, and interrupted-session recovery are
implemented. History uses Monday-based weeks and local calendar dates for
daily, monthly, and custom filters. Period summaries include count, total,
average, longest, and shortest session duration. Fun facts are bundled locally
and reshuffled without adjacent repeats. The optional Android floating timer
uses a foreground service and the existing SQLite database; Android
device-specific overlay and notification behavior has not yet been visually
tested.
