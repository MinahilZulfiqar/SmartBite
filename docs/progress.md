# SmartBite progress

## 28 December 2026 - Setup

**Done**
- Installed Git 2.56.1 and Flutter 3.50.4 (Dart 3.14.4).
- Set up the Android SDK on drive D:, with platform 36, command-line tools, NDK and CMake.
- Accepted the Android licences.
- Added the Flutter and Dart extensions to VS Code.
- Created the starter Flutter project for Android, plus web for quick checks in Chrome.
- Started Git and made the first commit. Secret files and the FYP report are ignored.
- Created the project folders.
- Made one theme file, `lib/core/theme/app_theme.dart`, with colours measured from the mockups, text styles, spacing, and a purple (user) and navy (admin) theme.
- Replaced the counter demo with a simple SmartBite screen, and wrote two small tests.
- Connected the phone with wireless debugging and ran SmartBite on it (Samsung Galaxy A23, Android 14).
- Wrote the database SQL, `supabase/migrations/20261228160000_create_tables.sql`: 10 tables, checks, triggers, grants and Row Level Security. All checks passed on a temporary local database, and it now runs on Supabase.
- Wrote made-up sample data, `supabase/seed.sql`: 5 restaurants, 75 menu rows, 11 links and 3 deals. It can be run again without duplicates. It is now on Supabase.
- Added go_router and Riverpod, with five bottom tabs: Home, Explore, Compare, AI Assistant and Profile. All except Home are simple empty screens for now.
- Added button, app bar and bottom tab styles to the theme, and white status bar icons on Home.
- Added Supabase. The project URL and publishable key go in the private `.env` file, and `.env.example` shows what is needed. Tested in the browser with the real project.
- Home shows the published restaurants through `RestaurantRepository`, with loading, empty and error states.
- Run the app with `flutter run --dart-define-from-file=.env`, or press F5 in VS Code.

**Problems we fixed**
- Build error "Unable to establish loopback connection": Java failed with the temp folder on C:. Using `D:\develop\tmp` as the temp folder for the build fixed it.
- The build could not download NDK 28.2.13676358 by itself, so we installed that version separately.
- Release build error "Could not close incremental caches": Kotlin's cache failed, most likely because the project is on C: and the Flutter packages are on D:. Fixed with `kotlin.incremental=false` in `android/gradle.properties`.
- Slow installs over Wi-Fi: a release build is about 18 MB instead of 83 MB, so it installs much faster. Build it with `flutter build apk --release --target-platform android-arm64 --dart-define-from-file=.env`.

**Where things are on this laptop**

| Item | Folder |
|---|---|
| Flutter | `D:\develop\flutter` |
| Android SDK | `D:\Android\Sdk` |
| Gradle cache | `D:\develop\gradle-cache` |
| Flutter packages | `D:\develop\pub-cache` |

**Still to do**
- Add the real logo and choose the font.
- Set the first admin, after login is built.
- Rest of Day 1: login, guest mode.
