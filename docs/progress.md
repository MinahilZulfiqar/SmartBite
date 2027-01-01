# SmartBite progress

Updated 1 January 2027. Keep this file under 60 lines. Finished details go at the end of `docs/history.md`. Claude reads that file only when I ask.

## Current status

| Day | Part | Status |
|---|---|---|
| 1 | Setup, database, login, guest mode | Done |
| 2 | Home, Explore, search, filters | Done |
| 3 | Restaurant page, full menu, links | Done |
| 4 | Admin: restaurants, menus, deals, dish photos | Done. Minahil added Grub Shack, the first real restaurant, with photos, and tested the admin screens |
| 5 | Compare and budget suggestions | Built and tested. Budget works on the phone. Compare is still to check there |
| 6 | Chatbot | Built: the Supabase function, the search step and the chat page. Works on the phone; three checks are left below |
| 7 | Bug fixes, install on phone, demo practice | Started: hard budget cases and places closed for the night are fixed |

- Offline browsing (planned for after the demo) is built, and Minahil tested it on the phone.
- Menu scanning is finished. Minahil scanned a real Grub Shack menu on the phone, corrected the draft and added it to the menu, and everything was right. "Scan menu" on the admin menu page reads a photo on the phone and shows the text.
- Menu scanning, step 2, is deployed and tried with a real admin login (`supabase/tests/scan_menu_try.mjs`): all 8 dishes were right. Groq can send a broken "ñ" or long dash; then Gemini is asked, which takes about 13 seconds instead of 5. The function `scan-menu` turns the photo and text into a draft in `ocr_extractions`. Groq `qwen/qwen3.8-27b` (a preview model) first, then Gemini. All model names are in `supabase/functions/_shared/ai.ts`. "Find the dishes" in the app sends the photo and text to it. Then the draft page opens (`draft_screen.dart`): compare with the photo, correct dishes, choose courses, delete a draft. The button at the bottom adds the chosen dishes to the menu and closes the draft. `draft_plan.dart` compares with the menu first: the same dish is not added again, and another price only changes the price.
- The map is built (`lib/features/map/`): the "Map" button on Explore shows the results as pins, and "Directions" on the restaurant page opens the phone's map app. "Near me" on Explore puts the nearest places first (`lib/core/utils/find_me.dart`, with `geolocator`). It asks for the location only after a tap, and the location stays on the phone.
- Favourites are built: hearts on the cards and the restaurant page, a Favourites page in Profile, and offline. "See reviews on Google" is on the restaurant page. We do not build our own reviews.
- Dish search is built: the "Dishes" tab in Explore lists a dish from every restaurant, the cheapest first. Minahil checked it on the phone.
- The free Groq account can use this model: 100 requests a day, 8,000 tokens a minute. One menu page of 8 dishes used about 2,300 tokens, and all 8 were correct.
- Nine real restaurants are published, and no sample ones. The real chatbot was asked about them and its mistakes are fixed: "for four people" opened the restaurant FOUR, the backup AI forgot words such as "breakfast" or added an area, "arabic food" gave only bread, and deals were ignored. The repairs are in `completeFilters` (`chat_search.dart`). `supabase/fix_menu_data.sql` corrected the menu data and was run once.
- Budget suggestions and the chatbot now suggest a meal for about 80% of the budget (85% at most with sides and drinks), because tax is about 16%. Before, it was always the cheapest meal. "Fast food under 3000" shows places and asks for how many people. For Coffee Shops, a place with only drinks suggests drinks. To check on the phone.
- `flutter analyze` shows no issues and all 383 app tests pass. The 31 function tests passed after the last function change.
- The newest chat function is live on Supabase. It shares its AI code with `scan-menu`, so deploy both after a change in `_shared`.

## Next step

1. Add a real coffee shop, because that category is empty.
2. Check the chatbot fixes on the phone.
3. Day 7: practise the demo.

## Phone checks

- Minahil checked everything on the phone on 31 December 2026, and all was right.
- Not checked on the phone: "Call to Book". No restaurant has only a phone number, so only the tests cover it.

## Open problems

- Chatbot, look at these again when there are more restaurants: "what about biryani?", "500 each?" or "what drinks do they have?" can forget the question before.
- Chatbot: after about 15 quick requests in one minute both AIs refused, probably because of the free limits. One message needs two requests, so do not send many messages quickly in the demo.
- Grub Shack: no address. "Grub run" has 2 burgers and 2 drinks but serves 1.
- Three Desi Oven prices have no check date: both Chicken Biryani portions and the half Chicken White Karahi. Java's karahi deal ends in 2031.
- Search guesses similar words when nothing exact is found, and a guess can be wrong: "stake" finds "shake".
- The app loads all restaurants and menus at once. With hundreds of restaurants, the first opening would get slow. Later openings show the saved data at once.
- Sign up with a new email works: Minahil tested it on 31 December 2026, and Confirm email is on. There may be a limit on emails per hour, so do not sign up many people quickly in the demo.
- `supabase/seed.sql` is not needed for the demo any more. It is only for sample data.
- Idea for later: hide the word "Full" on dishes that serve 1. Still to choose: the font. Still to get: real SB Special discount codes from restaurants.
- Deleting a restaurant does not delete its photos in `menu-scans` yet.

## Commit rule

- Do not add a `Co-Authored-By: Claude` line to commit messages, or a "Generated with Claude Code" line to pull requests. GitHub shows co-authors as contributors.
- Check before pushing: `git log origin/main..HEAD --grep="Co-Authored-By"` should show nothing.
- Do not push without asking.
