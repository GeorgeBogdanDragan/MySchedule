# MySchedule

Aplicație Flutter Android-first pentru un orar universitar personal, complet offline.

## Implementat
- **Azi**: săptămâna curentă + PARĂ/IMPARĂ + următoarea oră
- **Săptămână**: vedere luni-vineri
- CRUD activități: disciplină, specializare, an, tip, zi, interval, sală, toate/pară/impară, observații
- Setări semestru: început, sfârșit, paritatea săptămânii 1
- Detectare conflicte de interval
- Salvare offline în SharedPreferences
- Material 3 + accent **mov MySchedule** + dark mode automat
- Notificări locale oprite / 5 min / **10 min maxim**
- Reprogramarea notificărilor la modificarea orarului și după reboot
- **Widget Android mov 2×2**: următoarea oră, disciplină, sală, status/countdown
- **Widget Android mov 4×2**: interval, disciplină, sală, specializare/an, săptămână + PARĂ/IMPARĂ
- Tap pe widget -> deschide MySchedule pe ecranul **Azi**
- Butoane în Setări pentru pin 2×2 / 4×2 pe launcher, unde launcher-ul Android permite pinning

## Cum funcționează widgetul
Flutter serializează aparițiile viitoare din semestru în storage-ul comun `home_widget`. Provider-ele Android native citesc lista și aleg automat ora curentă/următoarea. Datele se sincronizează la pornirea aplicației, la adăugare/editare/ștergere și la schimbarea setărilor de semestru.

Widgeturile au și `updatePeriodMillis=1800000` (30 min), limita practică Android pentru update periodic. Orice modificare făcută în aplicație declanșează însă update imediat.

## Prima deschidere în Codex / Android Studio
Repository-ul conține sursa Flutter și fișierele native custom pentru widget. Dacă scaffolding-ul Android Gradle lipsește, Codex trebuie să îl completeze **fără să șteargă** fișierele existente din `android/app/src/main/`.

Pachetul Android folosit de codul widget este:

`ro.myschedule.myschedule`

Comenzi de bază:

```bash
flutter create --platforms=android --org ro.myschedule --project-name myschedule .
flutter pub get
flutter analyze
flutter test
```

### Important: desugaring pentru notificări
`flutter_local_notifications` necesită core library desugaring. În `android/app/build.gradle.kts`, Codex trebuie să păstreze configurația Flutter generată și să asigure:

```kotlin
android {
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

Dacă template-ul Flutter curent folosește Java 17, păstrează Java 17 și adaugă doar `isCoreLibraryDesugaringEnabled = true`; nu downgrade-ui toolchain-ul doar pentru snippet.

## APK instalabil

```bash
flutter build apk --release
```

APK:

`build/app/outputs/flutter-apk/app-release.apk`

Instalare prin ADB:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Widget pe Samsung
După instalare: long-press pe Home Screen -> **Widgets** -> **MySchedule** -> alege 2×2 sau 4×2. Alternativ, în MySchedule -> **Setări -> Widget Android** și folosește butonul de pin dacă launcher-ul îl suportă.

## Drepturi de autor

© 2026 George Bogdan Drăgan. Toate drepturile rezervate. Vezi [LICENSE](LICENSE).
