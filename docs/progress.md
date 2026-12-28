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
- Built login, sign up, forgot password, new password, guest mode and log out. Profile shows the name and email, or a Log in button for guests. All account code goes through `AuthRepository`.
- Checked with 18 tests that use a fake login, and as a guest in the browser. Not tested yet with a real account and real emails.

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

## 29 December 2026 - Logo, splash and account test

**Done**
- Made `logo.png` (S on a purple circle) and `logo_white.png` (white S, transparent) from `logo_white.jpeg`. The original JPEG files are kept, but are not packed into the app.
- Added the app icon, and changed the name under it to SmartBite.
- Added the native Android splash with no extra delay. Android 12 and newer allow only one plain colour, so the purple fade from the mockup shows only on Android 11 and older.
- Put the logo on login, sign up and the password reset pages. Checked the splash, login, sign up and icon on the phone.
- Created a real account and tested it (done by Minahil).
- Checked on a temporary local database that a user cannot change their own role: 106 general checks and 12 role checks passed. The first admin is set only in the Supabase SQL Editor.
- Added "Design changes from the mockups" to `CLAUDE.md`.
- Pushed the project to GitHub: https://github.com/MinahilZulfiqar/SmartBite. Removed the Claude co-author line from the old commits, so their IDs changed.

**Problems we fixed**
- Build error "launch_background not found" after deleting the old `drawable-v21` splash file: Gradle used old saved results. Deleting the saved resource folders in `build/app/intermediates` fixed it. `flutter clean` should also work.
- "Too many tries" on password reset: Supabase's built-in email service sends only 2 emails per hour for the whole project, and only to people in the project team.

**Where we are**

| Day | Part | Status |
|---|---|---|
| 1 | Setup, database, login, guest mode | Done, except setting the first admin |
| 2 | Home, Explore, search, filters | Next, not started |

**Next step**
1. Run the admin SQL for my account in the Supabase SQL Editor (needed before Day 4).
2. Start Day 2 with the Home screen: match the mockup, add the new logo, and fix the text sliding under the time and battery icons. Keep text at size 12 or larger, with names at 14 to 16.
3. Then Explore with search, then filters in a bottom sheet.

**Later**
- Before the demo: connect a separate email service (custom SMTP), so other people can sign up. Check that Confirm email is on.
- Choose the font.

**Commit rule**
- Do not add a `Co-Authored-By: Claude` line to commit messages, or a "Generated with Claude Code" line to pull requests. GitHub shows co-authors as contributors.
- Check before pushing: `git log origin/main..HEAD --grep="Co-Authored-By"` should show nothing.
