# SmartBite progress

Updated 31 December 2026. Keep this file under 60 lines. Finished details go at the end of `docs/history.md`. Claude reads that file only when I ask.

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
- `flutter analyze` shows no issues and all 364 app tests and 31 function tests pass.
- The newest chat function is live on Supabase. It shares its AI code with `scan-menu`, so deploy both after a change in `_shared`.

## Next step

1. Replace the sample restaurants with real, checked ones.
2. Day 7: practise the demo.

## Phone checks

- Minahil checked everything on the phone on 31 December 2026, and all was right.
- Not checked on the phone: "Call to Book". No restaurant has only a phone number, so only the tests cover it.

## Open problems

- Chatbot, look at these again when there are more restaurants: "what about biryani?", "500 each?" or "what drinks do they have?" can forget the question before.
- Chatbot: after about 15 quick requests in one minute both AIs refused, probably because of the free limits. One message needs two requests, so do not send many messages quickly in the demo.
- Burger Adda has a "Chicken karahi" without a course, so budget suggestions skip it.
- Grub Shack: no cuisines (the cuisine filter does not find it), no address and no phone. "Grub run" has 2 burgers and 2 drinks but serves 1. "Grub run" and "Grub box 2" have no price check date.
- Search guesses similar words when nothing exact is found, and a guess can be wrong: "stake" finds "shake".
- The app loads all restaurants and menus at once. With hundreds of restaurants, the first opening would get slow. Later openings show the saved data at once.
- Sign up with a new email works: Minahil tested it on 31 December 2026, and Confirm email is on. There may be a limit on emails per hour, so do not sign up many people quickly in the demo.
- On the day of the demo: run `supabase/seed.sql` again, so the sample deals are active and the price dates are fresh.
- Idea for later: hide the word "Full" on dishes that serve 1. Still to choose: the font. Still to get: real SB Special discount codes from restaurants.
- Deleting a restaurant does not delete its photos in `menu-scans` yet.

## Commit rule

- Do not add a `Co-Authored-By: Claude` line to commit messages, or a "Generated with Claude Code" line to pull requests. GitHub shows co-authors as contributors.
- Check before pushing: `git log origin/main..HEAD --grep="Co-Authored-By"` should show nothing.
- Do not push without asking.
