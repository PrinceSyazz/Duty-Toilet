# DUTY

DUTY is a playful, offline-first toilet-time tracker for Android. It is built
with Flutter and stores personal information on the device; there is no
registration or backend.

> **Development status:** Phase 1 is implemented: Flutter/Android project
> foundation, branded theme and reusable widgets, profile-selection UI, and
> synchronized swipe and bottom navigation. Profile data is currently held in
> memory and resets when the app restarts. SQLite persistence and the timer,
> history, recovery, and Android overlay features are planned for later phases
> and are not implemented yet.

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

Android overlay and notification permissions will be documented here when
those optional timer features are implemented. The current Phase 1 app does not
request special Android permissions.

## Project structure

```text
lib/
  app.dart
  main.dart
  models/
  screens/
  state/
  theme/
  widgets/
android/
test/
```

Profile state is intentionally in-memory in this foundation phase. SQLite,
timer and session models, statistics, and background services are not yet
included.
