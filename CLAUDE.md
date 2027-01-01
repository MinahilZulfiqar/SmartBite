# SmartBite

Flutter mobile app that helps people in Lahore decide where to eat. It puts restaurant menus, prices, deals, locations, and ordering and booking links in one place. Final Year Project, BSIT, University of the Punjab.

## Working with me

- I am Minahil, a UI/UX designer and frontend developer, building this alone. Use simple English.
- We build first. I will study the code afterwards for my viva, so keep it simple and readable, with short comments that explain why.
- Work on one small piece at a time. Say what you will do, do it, then tell me how to check it on my phone.
- Run `flutter analyze` and fix errors before saying something is done.
- If a decision changes the features, stack or database design, ask me first.
- At the end of each day, add what we built to `docs/progress.md` and remind me to commit. Do not push without asking.

## Stack (final, do not change without asking)

| Part | Choice |
|---|---|
| App, including admin screens | Flutter (Dart), Riverpod, go_router |
| Backend | Supabase: Auth, Storage, Edge Functions |
| Database | Supabase PostgreSQL with PostGIS |
| Security | Row Level Security |
| Offline data | One JSON file on the phone, with path_provider |
| Offline photos | cached_network_image, with a limit |
| OCR | google_mlkit_text_recognition (Android and iOS only) |
| Main AI | Gemini Flash, `gemini-3.5-flash-lite` |
| Backup AI | Groq, `openai/gpt-oss-20b` |
| Maps | OpenStreetMap through flutter_map |
| Phone's location | geolocator |
| Release | Android first |

Not used: Flask, custom JWT code, EasyOCR, OpenCV, DeepSeek, Google Maps, Drift. The FYP report still mentions some of these. This file wins over the report.

Check current docs for package versions and AI model names instead of relying on memory.

## Users

- **Guest:** browse, search, filter, compare, budget suggestions, chatbot.
- **Registered user:** guest features plus favourites and preferences.
- **Admin:** manages everything from admin screens inside this app. There is no restaurant owner role.

## Features

### Must have
1. Login, sign up, logout, password reset, guest mode
2. Browse by category: Desi, Fast Food, Continental, Coffee Shops
3. Search and filter by cuisine, area, price, active deals and open now
4. Restaurant page: details, hours, phone, deals, full menu, price status
5. Order Online and Book a Table links that open outside the app
6. Admin: add, edit, delete and publish restaurants, menus, deals and links
7. Compare two restaurants
8. Budget suggestions from total budget and number of people
9. AI chatbot
10. Offline browsing

### After that, in simple versions
11. OCR menu scanning with admin review
12. Map and "near me"
13. "See reviews on Google" link (instead of our own reviews)
14. Favourites and preferences

### Only if there is time
15. Dish search across restaurants (Dishes tab in Explore, cheapest first) - built
16. Report a wrong price
17. Roman Urdu in the chatbot

### Out of scope
Our own reviews and ratings, in-app ordering, payments, delivery tracking, table booking inside the app, restaurant owner accounts, custom AI models, web dashboard.

## Rules that matter

**Links**
- A restaurant can have several order links, such as its own site and a delivery app. "Order Online" opens its own website first, and a delivery app such as Foodpanda only when there is no website link. The label of a website link must contain the word "website".
- No booking link: show only "Order Online", if there is an order link.
- No links but a phone number: show "Call to Book", which opens the dialler.
- If a link does not open, show a message.
- No link and no phone: hide the button.

**Prices**
- Prices are in PKR.
- Each menu item has a portion (half, full, per kg, serves 2, or small, medium and large for drinks) and a price-verified date.
- Each menu item has a course (main, side, drink or dessert; empty until an admin chooses it) and serves, the number of people one portion is enough for.
- The price filter uses the middle dish price of a restaurant, called "Typical dish" in the app. The cheapest dish, such as a naan, would make every place look cheap.
- Status: Verified (checked in the last 3 months); Verification Due (checked 3 to 4 months ago); Unverified (checked more than 4 months ago, or never).
- If a price changes without a new check, it becomes Unverified.

**Budget suggestions**
- The rules are plain code in `lib/data/models/budget_plan.dart`, not AI. The chatbot must use the same function.
- For each restaurant: one meal close to the budget. The main dish with the highest price that serves everyone and still leaves money for sides and drinks, then the cheapest sides, then drinks. Sides and drinks are added only when there is enough money for everyone to get one.
- Aim for 80% of the budget, because tax (about 16%) and delivery come on top. Sides and drinks can bring it to 85% at most. If even the cheapest mains cost more than that, but not more than the budget, the restaurant is still shown, after the others.
- Compare all portions of a dish, so 4 people get one large pizza and not four small ones that cost more. No dish that is only for more people than the group, unless it is the cheapest choice.
- For the category Coffee Shops, a place with only drinks suggests drinks, also close to 80% of the budget. Without that category it is skipped, because coffee is not dinner.
- The meal closest to the budget comes first. Never call it the "best" meal, because a higher price is not better food.
- Open places come first. Places that are only closed for the night are included, with "Closed now • opens 11:00 AM". Skip only places that are temporarily or permanently closed.
- The chatbot can ask for a dish, such as karahi. Then the meal is built around that dish. Only real dishes count, not the cuisines of a restaurant.
- In the chatbot, a dish and a budget without a number of people, such as "burger under 1500", gives a list of matching dishes instead of a meal: at most three restaurants and three dishes each, the cheapest first.
- In the chatbot, a budget without a dish and without a number of people, such as "fast food under 3000", shows places where the typical dish is within the budget, and asks for how many people. An answer such as "4 people" keeps the rest of the question.
- Never go over the budget. Skip dishes that are not available or have no course. If nothing fits, show the lowest budget that works.

**Chatbot**
1. The AI turns the message into filters: cuisine, budget, people, area. Our own code finds restaurant names in the message.
2. Our own code finds the matches in the restaurants that are already loaded: `lib/data/models/chat_search.dart`, with the budget and Explore rules.
3. The AI writes a reply using only those results.
- It must never invent restaurants, dishes or prices. If nothing matches, it says so.
- If Gemini fails, use Groq. If both fail, send the user to normal search.
- Never send names, emails or phone numbers to an AI service.

**OCR**
- Menu photo, then ML Kit text, then AI structuring, then an editable draft, then admin approval, then publish.
- Nothing from OCR is published without admin review.

**Offline**
- Browsing screens read data through repository classes, never directly from Supabase in widgets.
- We use one JSON file instead of Drift. The app already loads all restaurants into memory and searches there, so a database on the phone would add work without a benefit.
- After each successful load, the published restaurants and the time are saved in that file (`lib/offline/saved_restaurants.dart`).
- Everything for this feature is in `lib/offline/`. Lines in other files that use it are marked with `OFFLINE`, so it is easy to remove. The steps are at the top of `saved_restaurants.dart`.
- When the app opens, it shows the saved data at once, then loads new data and updates the screens. If loading fails, the saved data stays. A damaged file is ignored.
- Chrome has no offline saving. The app works there as before.
- Works offline: search, filters, menus, compare, budget, and seeing favourites.
- The ids of the favourites are in their own small file (`lib/offline/saved_favourites.dart`), with the user id. A logout deletes it. Changing a favourite needs internet.
- Needs internet: chatbot, map, links, login, changing favourites.
- When the last load failed, show a small banner: "You're offline. Prices last updated 2 days ago." Hide it after a successful load. Always hide expired deals.
- Load again when people come back to the app.
- Photos that people have seen also show offline (`lib/core/widgets/saved_photo.dart`). About 100 are kept, the last used ones. The others show our placeholder. Use `SavedPhoto` for every photo, not `Image.network`.
- The chatbot, login, order and booking links, and admin say clearly that they need internet. Links check the connection first (`lib/core/utils/internet.dart`), because the browser also opens without internet.

**Maps**
- Show the OpenStreetMap attribution, send a proper app user agent, and do not bulk-download tiles.

## Database

Tables: `profiles`, `restaurants`, `restaurant_links`, `menus`, `menu_items`, `deals`, `reviews`, `favorites`, `user_preferences`, `ocr_extractions`. Later, if built: `price_reports`.

- `profiles.id` references `auth.users`. Do not store passwords or a second copy of the email.
- Restaurants have a status: `draft` or `published`. Guests and users only see published ones.
- Availability status saves its last-updated time automatically.
- One favourite per user per restaurant.
- The `reviews` table exists but the app does not use it, because we do not build our own reviews.
- Deals need an end date on or after the start date.
- Deals have a type: `restaurant` (normal), `sb_special` or `bank_card`. Bank card deals must have a bank name.
- SB Special deals are discount codes that we ask restaurants for. People enter the code on the restaurant's website when they order. Every SB Special deal must have a `promo_code`, and everyone can see it, also guests.
- Turn on Row Level Security for every table:
  - everyone can read published restaurants and their menus, deals, links and reviews
  - users can only read and change their own profile, favourites, preferences and reviews
  - only admins can change restaurants, menus, deals, links and OCR records
  - users must never be able to change their own role
- Keep all SQL in `supabase/migrations/`.

## Secrets

- The app may contain only the Supabase URL and the publishable (anon) key.
- Gemini and Groq keys live only in Supabase Edge Function secrets.
- Never put the service_role or secret key, or the database password, in the app, in Git or in chat.
- Keep `.env` files and `docs/report.pdf` in `.gitignore`.

## Design

- My mockups are in `docs/report.pdf`, pages 59 to 63. Match them: purple main colour, white cards, rounded corners, dark navy admin area.
- Bottom navigation: Home, Explore, Compare, AI Assistant, Profile.
- Put colours, text styles and spacing in one theme file.
- Every data screen needs loading, empty, error and offline states.
- The mockups show owner names and "pending approvals". Ignore owners. "Pending" means a draft restaurant.

## Design changes from the mockups

Apply each one when we build that screen, not before.

- Admin area: use bottom tabs or a menu button instead of the sidebar, which takes up too much of the phone's width.
- Profile: show "Platform administration" only to admins.
- Restaurant page: add an "Order Online" button next to "Book a Table".
- Filters: open them in a bottom sheet instead of filling the top of the results page.
- Text size: at least 12, and 14 to 16 for names and prices.
- Price status: use three labels (Verified, Verification Due, Unverified), each with an icon and text, not colour alone.
- Home (built):
  - No notification bell, because the app has no notifications.
  - "Lahore, Pakistan" is plain text without an arrow, because there is only one city.
  - Guests see a person icon and a greeting without a name.
  - Four categories (Desi, Fast Food, Continental, Coffee Shops) instead of five cuisines, with one icon style instead of emojis. They become two rows on small phones or with large text.
  - No filter icon in the search bar, because nothing on Home is filtered. The filters are on Explore.
  - The banner shows our logo instead of a food photo, and has no small label or extra line.
  - New "Deals and discounts" section. "View all" opens a deals screen with the filters All, SB Special and Bank card discounts. It is hidden when no deal is active.
  - "Popular restaurants" instead of "Popular near you", because we use the phone's location only after a tap on "Near me" in Explore. Cards also show the lowest menu price and a deal badge.
  - No ratings, because we have no reviews of our own. A heart on each restaurant card.
- Explore (built):
  - The filter button is next to the search field, with the number of active choices. It opens a bottom sheet for price, cuisine and area.
  - Chips: All, Open now, With deals and the four categories. No rating chip, because we have no ratings.
  - Cards show "Open now" or "Closed now" and the typical dish price. The strip says "View menu" instead of "View verified menu", because not every price is verified.
  - A search shows places that match by name, area or cuisine first, then places with the most matching dishes. Cards show at most two matching dishes, such as "Chicken Karahi, Chicken Handi +3 more", so people see why a place was found.
  - A "Map" button at the top opens the map page. No "Sort: Recommended", because we have nothing real to sort by yet.

- Dish search (built, it has no mockup):
  - Easy to remove: other files mark its lines with `DISH SEARCH`, and the steps are at the top of `lib/data/models/dish_search.dart`.
  - "Restaurants" and "Dishes" tabs under the search field of Explore, with the same search text. Home and the chatbot always open "Restaurants".
  - Sorted by price only. Each portion is its own card and always shows its portion, because a half is cheaper but not always the better deal.
  - Cards show the restaurant, area and price check, and open the restaurant page. "Near me" adds the distance but does not change the order.
  - The filters choose the restaurants, so the price filter still uses the typical dish price. No "With deals" chip here, because a deal belongs to a restaurant and not to one dish.
- Favourites (built):
  - The heart changes at once. If saving fails, it changes back with a message.
  - The Favourites page opens from Profile and uses the Explore cards, the newest first.
  - Guests are asked to log in. The login opens on top, so they come back to the same page.
- Near me (built, it has no mockup):
  - A chip on Explore puts the nearest places first and shows "About 2.3 km away" on the cards, in a straight line. Places without a location come last.
  - The app asks for the location only after a tap. It is never saved or sent anywhere, and is forgotten when the app closes.
- Map (built):
  - Easy to remove: other files mark its lines with `MAP PAGE`, and the steps are at the top of `lib/features/map/map_screen.dart`. Keep new map lines marked too.
  - Its own page with the same search and filters as Explore. Each pin has the restaurant's name and round photo, or the category icon without a photo; a tap shows the Explore card under the map.
  - The page says how many results have no location yet.
  - "Directions" is in the info card of the restaurant page, and opens the phone's map app. No location: no button.
- Restaurant page (built):
  - "Order Online" and "Book a Table" are light purple buttons under the name, so "View full menu" stays the main button.
  - A heart on the photo. No rating or share button.
  - A small "See reviews on Google" button under the area. It opens a Google Maps search with the name, area and Lahore, outside the app. Never store or show Google ratings. Hidden for sample restaurants.
  - Hours, address, phone and reported availability are together in one card with labels.
  - "From the menu" instead of "Popular dishes", because we cannot measure popular. It shows one dish from each menu section, at most five.
  - Dishes are a list instead of photo cards, because a list is easier to scan. A dish with a photo shows it small beside the name, and a tap opens the whole photo. Dishes without a photo have no empty box. There is one small price status label under the "From the menu" heading, next to the prices, instead of a big box, and no label on each dish: "Prices verified • Updated 2 days ago" (light purple) only when every price is verified, "Prices unverified" (light red) when every price is unverified, and "Verification due" (light orange) for everything in between.
  - The photo area is smaller when there is no photo.
  - "Compare" is at the bottom beside "View full menu". It changes to "Added", and a second tap removes the restaurant.
- Compare (built):
  - The same light top as Explore instead of the purple block, so the main pages look like one app.
  - Two restaurants, not more, because three columns make the text too small.
  - Only facts: typical dish price, price range, price status, active deals, opening status and area. No rating (we have none) and no distance (it is on the Explore cards, when "Near me" is on).
  - "Lowest price" on the lower typical dish price, instead of "Best value" and "Affordability", because those are opinions. No label when both prices are the same.
  - A note says that prices are not an exact match when the categories are different.
  - Labels are above the values, and each restaurant has its own "View" button.
  - The choices are forgotten when the app closes.
- Budget suggestions (built, it has no mockup):
  - Opens from the "Eat within your budget" card on Home, under the AI banner.
  - One meal for each restaurant, the one closest to the budget first. Only prices that are not verified have a label.
  - Deals, tax and delivery are not counted, and the page says so.
  - When a meal needs less than half of the budget, the card says "Your budget is more than enough for 2 people here." We do not add food only to use the money.
- AI Assistant (built):
  - The same light top as Explore and Compare instead of the purple block.
  - No "Online • Database connected", because we do not measure it. No history button: the chat is forgotten when the app closes, and after a login or logout. A "New chat" button is there instead.
  - Real cards under the reply: the budget card for a meal, and the Explore card for a place. At most three. No "Top recommendation" label, because it is an opinion, and no "Compare" button, because it is on the restaurant page.
  - Three example questions, and a note that messages go to an AI service, so people should not write personal details.
- Full menu page (built, it has no mockup):
  - Opens from "View full menu". Category tabs use the same chips as Explore and stay on screen while scrolling.
  - Search looks in the whole menu, so it goes back to the "All" tab.
  - Dishes show the same small photo as on the restaurant page.
  - A dish with more portions is shown once, with one price line for each portion.
  - Dishes that are not available are hidden.
- Admin login and dashboard (built):
  - A menu button in the navy top bar replaces the sidebar. It has "Back to the app" and "Log out" for now.
  - Three real totals: All restaurants, Published and Draft. No growth numbers or "Healthy" label, because we do not measure them.
  - "Recently added" shows the four newest restaurants with their status, instead of owner names.
  - No notification bell.
  - The admin login says "restaurants, menus and deals" and not "users", because admins do not manage users in the app.
- All admin forms (built): ask "Leave without saving?" when something was changed.
- Admin restaurants (built):
  - Tap a card in the list to open one page with the status, details and links of that restaurant. Edit, publish and delete are there, not on every card.
  - "Draft" instead of "Pending", and "Published" instead of "Active".
  - The form opens on its own page with one Save button at the bottom, instead of a pencil next to every line.
  - Links are saved one by one: "Restaurant website", or a typed app name.
- Admin menu (built, it has no mockup):
  - Opens from the "Menu" card of a restaurant. Dishes are grouped by section, with search and an "Add dish" button.
  - One form for a dish with all its portions, and one price for each portion.
  - Prices are checked for the whole menu, not for each dish. One card at the top shows the price status and check date, and "Prices checked today" marks every price after a question.
  - "Save and add another" keeps the section, the course and the portions.
- Admin deals (built, it has no mockup):
  - Opens from the "Deals" card of a restaurant. Deals are grouped: Active now, Starts later, and Ended.
  - The form asks for a bank name only for a bank card deal, and for a promo code only for an SB Special deal.
  - "All deals" in the admin menu lists the deals of every restaurant, the one that ends first on top. Deals in their last week say "Ends in 3 days". New deals are added only on the page of a restaurant.

## Folder structure

```
lib/
  core/          theme, router, constants, shared widgets
  data/          models, repositories
  features/      auth, home, explore, map, favourites, restaurant, compare,
                 budget, chatbot, profile, admin
  offline/       saved restaurants and the offline banner
supabase/
  migrations/    SQL files
  functions/     Edge Functions
  tests/         tests for the Edge Functions
docs/            report.pdf, progress.md
```

## 7-day demo plan

| Day | Build |
|---|---|
| 1 | Setup, database, login, guest mode |
| 2 | Home, Explore, search, filters |
| 3 | Restaurant page, full menu, links |
| 4 | Admin: restaurants, menus, deals |
| 5 | Compare and budget suggestions |
| 6 | Chatbot |
| 7 | Bug fixes, install on phone, demo practice |

Demo data: 5 restaurants with about 15 dishes each. Clearly label sample data, and replace it with real, checked data before the final submission.

If a day overruns, move the chatbot to week 2. Do not skip day 7.

After the demo: offline, OCR, map, favourites, more restaurants, then proper testing.

## Git

- Repository: https://github.com/MinahilZulfiqar/SmartBite
- Small commits with clear messages.
