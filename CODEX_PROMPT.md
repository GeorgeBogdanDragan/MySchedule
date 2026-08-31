# Codex task — MySchedule

The complete MySchedule Flutter source is stored in `.codex_payload/chunk_00` through `.codex_payload/chunk_04` as consecutive Base64 chunks of a ZIP archive.

Before doing anything else:

```bash
cat .codex_payload/chunk_00 .codex_payload/chunk_01 .codex_payload/chunk_02 .codex_payload/chunk_03 .codex_payload/chunk_04 | base64 -d > /tmp/MySchedule.zip
unzip -o /tmp/MySchedule.zip -d /tmp/myschedule_src
cp -a /tmp/myschedule_src/MySchedule/. .
rm -rf .codex_payload MySchedule_Codex_Widget_Purple_v1.1.zip
```

Then complete any missing Flutter Android scaffolding without deleting the custom files under `android/app/src/main/`.

Requirements that MUST remain intact:
- Android-first Flutter app named MySchedule, Romanian UI, offline-first/no backend/login/Firebase.
- Material 3, automatic dark mode, purple theme.
- Screens: Azi, Săptămână, Orar, Setări, Add/Edit class.
- Semester week number and PARĂ/IMPARĂ calculated from semester start and configured week-1 parity.
- Class fields: discipline, specialization, year/program, activity type, weekday, start/end, room, all/even/odd, notes.
- Conflict detection.
- Notifications may be OFF, 5 min or 10 min only. NEVER schedule a class notification more than 10 minutes before start.
- Preserve Android notification reboot receivers.
- Preserve purple Android widgets 2×2 and 4×2 and `home_widget` integration. Tapping widget opens Azi.
- Package/namespace compatibility: `ro.myschedule.myschedule`.
- Configure core library desugaring required by `flutter_local_notifications` while retaining the current Flutter template Java toolchain.

After reconstruction run:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Fix build/analyzer/test errors while preserving the requirements above. Confirm both AppWidgetProviders are packaged and Android launches. The desired output is a working release APK at `build/app/outputs/flutter-apk/app-release.apk`.
