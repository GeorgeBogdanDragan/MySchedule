# Prompt pentru Codex — MySchedule

Lucrează direct în acest repository și finalizează/build-uiește aplicația Flutter `MySchedule` pentru Android.

## Funcționalitate obligatorie deja implementată — NU o elimina
1. Android-first, Flutter + Material 3, UI în română.
2. Funcționare complet offline.
3. Paritatea săptămânii calculată din data de început a semestrului și setarea „Săptămâna 1 = pară/impară”.
4. Activitate: disciplină, specializare, an, tip, zi, start, end, sală, toate/pară/impară, observații.
5. Detectare suprapuneri înainte de salvare.
6. Notificări: Oprit / 5 / 10 minute. NICIODATĂ >10 minute înainte.
7. SharedPreferences pentru V1; fără backend/cloud.
8. Dark mode automat + accent mov MySchedule (#7C4DFF / #9B7BFF dark).
9. Receiver-ele pentru notificări după reboot trebuie păstrate.
10. Widget Android mov implementat cu `home_widget`:
   - 2×2: următoarea oră, disciplină, sală, status.
   - 4×2: interval, disciplină, sală, specializare/an, Săpt. X + PARĂ/IMPARĂ.
   - tap pe widget deschide ecranul Azi.
   - butoane de pin în Setări.

## Fișiere importante widget
- `lib/services/widget_service.dart`
- `android/app/src/main/kotlin/ro/myschedule/myschedule/MyScheduleWidgetProviders.kt`
- `android/app/src/main/res/layout/myschedule_widget_small.xml`
- `android/app/src/main/res/layout/myschedule_widget_medium.xml`
- `android/app/src/main/res/xml/myschedule_widget_small_info.xml`
- `android/app/src/main/res/xml/myschedule_widget_medium_info.xml`
- `android/app/src/main/res/drawable/myschedule_widget_bg.xml`
- `android/app/src/main/res/drawable/myschedule_badge_bg.xml`
- `android/app/src/main/AndroidManifest.xml`

## Primul task Codex
1. Verifică dacă scaffolding-ul Flutter Android este complet. Dacă nu, completează-l cu:
   `flutter create --platforms=android --org ro.myschedule --project-name myschedule .`
   Nu pierde fișierele custom de widget din `android/app/src/main/`.
2. Confirmă că namespace/applicationId și package-ul Kotlin sunt compatibile cu `ro.myschedule.myschedule`.
3. Rulează `flutter pub get`.
4. Configurează core library desugaring cerut de `flutter_local_notifications` în `android/app/build.gradle.kts` sau echivalentul Groovy, păstrând Java/Kotlin toolchain-ul generat de Flutter.
5. Rulează `flutter analyze` și repară toate erorile.
6. Rulează `flutter test` și repară testele.
7. Build: `flutter build apk --release`.
8. Confirmă că în APK sunt înregistrate ambele AppWidgetProvider-e și că aplicația pornește pe Android.

## Reguli de produs
- Nu introduce login, cont, Firebase sau cloud în V1.
- Nu schimba notificările peste 10 minute.
- Nu elimina tema mov.
- Nu transforma widgetul în WebView/Flutter view; păstrează widget Android nativ prin `home_widget`.
- Dacă launcher-ul nu permite pin programatic, butonul poate eșua silențios/afișa mesaj, dar widgetul trebuie să rămână disponibil în selectorul Android de widgeturi.
- Prioritate: build stabil pe Android modern (Samsung/One UI inclusiv Android 16), apoi polish.
