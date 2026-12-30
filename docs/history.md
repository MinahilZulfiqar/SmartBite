# SmartBite history

Finished work, the newest day at the end. The current status is in `progress.md`.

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

## 29 December 2026 - Logo and account test, then Day 2 to Day 4, and Compare

**Done**
- Made `logo.png` (S on a purple circle) and `logo_white.png` (white S, transparent) from `logo_white.jpeg`. The original JPEG files are kept, but are not packed into the app.
- Added the app icon, and changed the name under it to SmartBite.
- Added the native Android splash with no extra delay. Android 12 and newer allow only one plain colour, so the purple fade from the mockup shows only on Android 11 and older.
- Put the logo on login, sign up and the password reset pages. Checked the splash, login, sign up and icon on the phone.
- Created a real account and tested it (done by Minahil).
- Checked on a temporary local database that a user cannot change their own role: 106 general checks and 12 role checks passed. The first admin is set only in the Supabase SQL Editor.
- Set my account as the first admin in Supabase (done by Minahil).
- Added "Design changes from the mockups" to `CLAUDE.md`.
- Pushed the project to GitHub: https://github.com/MinahilZulfiqar/SmartBite. Removed the Claude co-author line from the old commits, so their IDs changed.
- Started Day 2. `RestaurantRepository` now loads all published restaurants with their menus, deals and links in one request.
- Search and filters run on the phone (`lib/data/models/restaurant_filter.dart`): search text, category, cuisine, area, price range, open now and active deals. The price filter uses the middle dish price of a restaurant, because one cheap naan would make every place look cheap.
- Explore has a working search box.
- Built the Home screen from the mockup: header, greeting, search bar, AI banner, categories, deals and discounts, and popular restaurants. Each part is a small widget in `lib/features/home/widgets/`.
- Home opens Explore with the keyboard ready or a category selected.
- Added a deals screen (`lib/features/deals/deals_screen.dart`) that opens from "View all" on Home. Filters: All, SB Special (a discount code with a Copy button, for the restaurant's website) and Bank card discounts.
- Added deal types and a bank name to the database: `supabase/migrations/20261229120000_add_deal_types.sql`. Also added two sample deals. Checked on a temporary local database. Run on Supabase.
- Added discount codes: `supabase/migrations/20261229130000_add_promo_codes.sql`. Run on Supabase.
- Finished the Explore design: restaurant cards, number of results, quick chips (All, Open now, With deals and categories) and a filter sheet for price, cuisine and area.
- "Open now" uses the opening hours and the phone's time, also for places that close after midnight. The logic is in `lib/data/models/opening_hours.dart`.
- Built the restaurant page. It is in `lib/features/restaurant/` and shows the photo, details, today's hours, phone, reported availability, active deals, a few dishes and one small price status label for the whole menu.
- Built the full menu page (`lib/features/restaurant/menu_screen.dart`): category tabs, search, and each dish with its description, portions and prices.
- Added "Order Online", "Book a Table" and "Call to Book" (`lib/features/restaurant/widgets/link_buttons.dart`). They open outside the app with the `url_launcher` package. A message shows if a link does not open.
- Changed the price rule: Verified for 3 months, then Verification Due, then Unverified after 4 months.
- Updated the sample data (`supabase/seed.sql`): every published dish has a description, and the restaurants show all three price labels. Run on Supabase.
- Added pull to refresh on Home, Explore, the restaurant page and the menu page. If it fails, the old list stays and a message shows.
- `flutter analyze` shows no issues and all 87 tests pass. Checked the new screens on the phone.
- Pushed Day 2 and Day 3 to GitHub.
- Wrote `supabase/migrations/20261229140000_add_drink_sizes_and_photo_bucket.sql`: small, medium and large portions, and a public `photos` bucket (JPEG, PNG and WebP, max 5 MB) that only admins can change. 33 checks passed on a temporary local database. Run on Supabase. Also added the three portions to `Portion` in `lib/data/models/menu.dart`. All 88 tests pass. An older app version cannot read the new sizes, so install the new one first.
- Started Day 4. Built the admin login (`/login/admin`, from "Platform administrator? Log in here") and the admin dashboard (`/admin`) in `lib/features/admin/`, with real totals for all, published and draft restaurants.
- `AdminGate` stands in front of every admin page and checks the role. Guests go to the admin login, and normal users see "Administrators only". Row Level Security in the database is the real protection.
- Profile shows "Platform administration" only to admins.
- Drafts are read only by `AdminRepository`. Home and Explore use `RestaurantRepository`, which asks for published restaurants only. `test/drafts_test.dart` protects this.
- `flutter analyze` shows no issues and all 101 tests pass.
- Built the admin restaurants: list with search and status, a page for each restaurant (`admin_restaurant_screen.dart`), and one form to add and edit (`restaurant_form_screen.dart`). New restaurants are drafts because the database makes them drafts.
- The form has details, opening hours (same every day, or each day), availability, cover photo and map coordinates. The checks are in `lib/features/admin/form_checks.dart`.
- Photos: added the `image_picker` package. It makes a photo at most 1600 pixels wide and high before the upload. Each restaurant has its own folder in the `photos` bucket, and old photos are deleted.
- Delete first says what will be lost: dishes, deals, links, photo, reviews and favourites.
- Checked saving, publishing and deleting on a temporary local database: 16 checks passed. All 125 app tests pass and the Android build works. Real photo uploads are not checked yet.
- Built the admin menu: `admin_menu_screen.dart` (all dishes by section, search, delete, and one "Prices checked today" button for the whole menu) and `dish_form_screen.dart` (section, name, portions and prices, availability, description, photo, "Save and add another").
- Each portion is a row in `menu_items`, but the form shows them as one dish and saves them in one request. The app makes the row IDs (`uuid` package), so trying again after bad internet does not add a dish twice.
- A new or changed price is Unverified until the whole menu is checked again, so the menu label then says "Verification due". The first dish of a restaurant also makes its "Main menu".
- The public menu now has a fixed order: the order in which dishes were added, then section and name. Before this, an edited dish moved to the end.
- Checked saving, checking and deleting dishes on a temporary local database: 10 checks passed. `flutter analyze` shows no issues and all 144 tests pass.
- Built the admin deals: `admin_deals_screen.dart` (active, later and ended deals, delete) and `deal_form_screen.dart` (type, bank name or promo code, title, discount, dates, terms). No database change was needed.
- The end date cannot be before the start date. The calendar does not offer earlier days, the form checks it again, and the database refuses it too. A deal of one day is fine.
- Checked saving and deleting deals on a temporary local database: 13 checks passed.
- Added "All deals" to the admin menu (`admin_all_deals_screen.dart`): the deals of every restaurant, with the filters All, SB Special and Bank card discounts. `flutter analyze` shows no issues and all 159 tests pass.
- Tested who can open the admin pages (`test/admin_access_test.dart`). For all 12 admin addresses: a guest goes to the admin login, a normal user sees "Administrators only", and an admin gets in. Also checked on the real Supabase as a guest: no drafts, no profiles, and no changes to restaurants, menus, deals or links. The rules for normal users are checked on a temporary local database (72 checks in total).
- All admin forms ask "Leave without saving?" after a change, with the phone's back button and the arrow at the top. The link form did not ask before, so typed links could be lost. Fixed.
- `flutter analyze` shows no issues and all 169 tests pass. The new version is installed on the phone and starts without errors.
- Dish photos now show on the full menu and the restaurant page (`lib/features/restaurant/widgets/dish_photo.dart`): small beside the name, and a tap opens the whole photo with zoom. Dishes without a photo look the same as before. `flutter analyze` shows no issues and all 171 tests pass. Not checked with a real uploaded photo yet.
- Combos with a fixed price, such as "Grub Box 1 for Rs. 740", can be added as dishes in a section like "Deals & Combos", because our deals have no price. A deal is for an offer with an end date.
- Pushed Day 4 and the dish photos to GitHub.
- Started Day 5. Built Compare in `lib/features/compare/`: choose two restaurants in the Compare tab or with the "Compare" button on a restaurant page, and see their prices, deals, opening status and area side by side. It uses the restaurants that are already loaded, so there is no database change.
- Decided to compare only two restaurants, not three. `flutter analyze` shows no issues and all 179 tests pass. Checked in a browser with the real data, not on the phone yet.
- Search results now show the best matches first: places that match by name, area or cuisine, then places with the most matching dishes. Each card shows up to two matching dishes, so people see why a place was found. All 186 tests pass. Checked in a browser with the real data, not on the phone yet.
- Made search fast enough for more restaurants. A test with 50 made-up restaurants of 40 dishes took 348 ms for one search, and now takes 16 ms (on the computer). The app remembers the words of each dish, and Explore builds only the cards near the screen.

**Problems we fixed**
- Searching "burger" did not find Grub Shack, because Explore looked only at dish names. It now also looks at the section and description of dishes, and "burgers" finds "burger" (`lib/core/utils/search_text.dart`). Dishes that are not available no longer count.
- More search problems, found by trying about 40 searches on the real data. "latte" found "platter", "ice cream" found iced coffee and creamy pasta, and "grubshack" or "cheeseburger" found nothing. Now a word must start like the search word, all food words must be about the same dish, spaces do not matter, and one wrong letter is accepted when nothing exact is found ("kebab" finds "kabab"). A wrong guess is still possible: "stake" finds "shake".
- Old filters could hide a search. A search from Home now starts without filters, and Explore says "Hidden by your filters" with a button to remove them. All 184 tests pass.
- Build error "launch_background not found" after deleting the old `drawable-v21` splash file: Gradle used old saved results. Deleting the saved resource folders in `build/app/intermediates` fixed it. `flutter clean` should also work.
- "Too many tries" on password reset: Supabase's built-in email service sends only 2 emails per hour for the whole project, and only to people in the project team.

## 30 December 2026 - Course and serves

**Done**
- Wrote `supabase/migrations/20261230100000_add_course_and_serves.sql`: `course` (main, side, drink, dessert, or empty) and `serves` (1 to 50, default 1) for each menu item. Budget suggestions will need both.
- The dish form asks for one course for the dish, and the number of people for each portion (`lib/features/admin/widgets/serves_field.dart`). "Serves 2" always saves 2. The sample data has both fields.
- 18 checks passed on a temporary local database, and all 188 app tests pass. Not checked on the phone yet.

**Budget suggestions (Day 5)**
- Course and serves are live on Supabase. Grub Shack's dishes have their courses.
- Built the budget rules in `lib/data/models/budget_plan.dart` and the page in `lib/features/budget/`. It opens from a card on Home.
- A test compares 500 random menus with a slow method that tries every combination: always the cheapest mains, enough for everyone, and never over the budget.
- Moved `FieldLabel`, `ChoiceField` and the people buttons from the admin folder to `lib/core/widgets/`, because both areas use them.
- Fixed: on a small phone with large text, "Use Rs. 960" would have crashed, because the form was scrolled away.
- `flutter analyze` shows no issues and all 205 tests pass. Checked in a browser with the real data, not on the phone yet.

**Chatbot, part 1 (Day 6)**
- Wrote the Edge Function `supabase/functions/chat/index.ts`. Step "understand" turns a message into filters, and step "reply" writes a short answer about our own results. Gemini is asked first, then Groq.
- It hides emails and phone numbers before the AI sees them, checks every value from the AI, and throws away a reply with a number that is not in our results.
- Chose `gemini-3.6-flash`: stable, a free tier, and a "minimal" thinking level for speed. Google may use free tier messages to improve its products.
- 12 tests with fake AI answers pass: `node --test supabase/tests/chat_test.mjs`. 17 tests pass now.
- First test with the real AIs: correct answers, but 6 to 9 seconds. The logs showed that `gemini-3.6-flash` was too busy (503) or timed out, so Groq answered most messages. Changed to `gemini-3.5-flash-lite`, a 4 second wait, and a one-minute break from Gemini after a failure.
- Second test: 0.7 to 4.6 seconds for each step. Fixed two mistakes that it found: "700 each" for 3 people was multiplied twice (6,300 instead of 2,100), and "bbq" got the category fast food.

**Chatbot, part 2: the search step**
- Wrote `lib/data/models/chat_search.dart`. It turns the AI's filters into meals (when there is a budget) or places, at most three cards, and makes the short list of facts that the AI may use in its reply.
- The budget rules can now plan around a dish. Names and sections count first, and descriptions only when they find nothing.
- When an area has nothing, it shows other areas and says so. At night it shows the closed places instead of a meal.
- Tried with a copy of the real data. Tests are in `test/chat_search_test.dart`.

**Chatbot, part 3: the chat page**
- `chat_repository.dart` talks to the Supabase function. `chat_provider.dart` runs the three steps and remembers the last food question. `chatbot_screen.dart` shows the messages.
- When the AI cannot write the reply, the app shows the cards with its own text. When both AIs fail or there is no internet, it shows "Try again" and "Open Explore".
- The AI gets only the main dish and total of each meal, because it repeated everything that the cards show.
- Tests are in `test/chatbot_test.dart`.

**Hard budget cases (Day 7)**
- Tested very small budgets, 1 person, 50 people and wrong input ("abc", "3k", "-500", "12.5"), on the budget page and with the real AI. The meals never went over the budget.
- Fixed on the budget page: the error now explains what to type, and goes away as soon as the number is right.
- Fixed in the chatbot: more than 50 people gets a clear message instead of a plan for 50. The cards now say "For 4 people within Rs. 3,000", and ask how many people when nobody said it.
- Found on the phone and fixed: when the places were closed, the AI called a dish price the "lowest budget". The app now writes that answer itself.
- Found on the phone and fixed: "food in gulberg" after a karahi question searched for karahi. The AI now only says whether a message is a follow-up, and our own code in the function combines it with the question before.

**Closed for the night**
- The budget page and the chatbot now also suggest places that are only closed for the night, with "Closed now • opens 11:00 AM". Open places come first. Places that are temporarily or permanently closed are skipped.
- This also fixed the chatbot showing a burger for Rs. 850 under a budget of 800: closed places now follow the budget too.
- When the reply step fails, the cards show with a ready-made sentence. This was there already, and now every kind of failure has a test.

**Restaurant names in the chatbot**
- "Burger from grub shack" also showed Burger Adda, because the filters had no restaurant name. Now our own code finds the names in the message (`addNamedPlaces`), also "grubshack" or with one wrong letter.
- A follow-up stays at the same restaurant until the user names another place, area or category. The function tells the app what is a follow-up.
- When the restaurant does not have the dish, the app says so and shows only that restaurant.
- The reply said that LIL SMOKEY costs 1,499, which was the whole meal. The AI now gets the price of the dish and of the meal separately.

**Dish list in the chatbot**
- "Burger under 1500" showed one meal with the cheapest burger and a shake, so people did not see the other burgers. Without a number of people, it now lists the matching dishes within the budget. With a number of people it is still a meal.
- At most three restaurants and three dishes each ("+4 more"), so it stays short with many restaurants. The app writes this text itself, so it needs one AI request less.

**Offline browsing**
- After each successful load, the restaurants and the time are saved in one JSON file (`saved_restaurants.dart`). It is the answer from Supabase as it is, so the same `Restaurant.fromJson` reads it.
- When the app opens, it shows the saved restaurants at once, then the new ones. If loading fails, the saved ones stay. A damaged file is ignored, and the next load replaces it.
- We chose a JSON file instead of Drift, because the app already searches in memory.
- A small banner says "You're offline. Prices last updated 2 days ago." when the last load failed (`offline_banner.dart`).
- The app loads again when people come back to it (`reload_on_reopen.dart`).
- The chatbot, login, links and admin now say that they need internet. Fixed: without internet the chatbot said "busy".
- Photos that people have seen are kept with `cached_network_image` (`saved_photo.dart`), about 100. The others show the category icon, and are tried again when the internet is back. Chrome saves nothing.
- Everything is in `lib/offline/`, and lines in other files are marked with `OFFLINE`. The steps to remove it are at the top of `saved_restaurants.dart`.
- Tests are in `test/offline_test.dart`.
