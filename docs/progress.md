# SmartBite progress

Updated 30 December 2026. Keep this file under 60 lines. Finished details go at the end of `docs/history.md`. Claude reads that file only when I ask.

## Current status

| Day | Part | Status |
|---|---|---|
| 1 | Setup, database, login, guest mode | Done |
| 2 | Home, Explore, search, filters | Done |
| 3 | Restaurant page, full menu, links | Done |
| 4 | Admin: restaurants, menus, deals, dish photos | Built and tested. Saving on the phone is still to check |
| 5 | Compare and budget suggestions | Built and tested. On the phone, budget is checked only while the restaurants were closed |
| 6 | Chatbot | All three parts are built: the Supabase function, the search step and the chat page. Works on the phone; more checks are below |
| 7 | Bug fixes, install on phone, demo practice | Started: hard budget cases are tested and fixed |

- `flutter analyze` shows no issues and all 238 app tests and 20 function tests pass.
- The code up to `8b3d33e` (budget, chatbot and the hard budget cases) is on GitHub.

## Next step

1. Deploy `supabase/functions/chat/index.ts` once more on Supabase. Until then, the chatbot mixes a new question with the one before.
2. Finish the phone checks below.
3. Day 7: fix what the phone checks find, install the app on the phone, and practise the demo.

## Still to check on the phone

- AI Assistant, between 1 PM and 11 PM: an example question, a follow-up such as "and for 6 people?", and a question with the internet off.
- Budget suggestions, between 1 PM and 11 PM: a normal budget and a very low one.
- Dish form: choose a course and the number of people, save, and open the dish again.
- Search "chicken" and "burger" in Explore, and scroll through the results.
- Compare: choose two restaurants, in the tab and from a restaurant page.
- With the real admin account, on a draft restaurant: save and delete a restaurant, dish, deal and link.
- Add a real photo to a dish. This is the first real upload. It should show on the restaurant page and the full menu, and open bigger with a tap.
- With a real normal account: Profile should not show "Platform administration".
- "Call to Book". No sample restaurant has only a phone number, so only the tests cover it.

## Open problems

- Chatbot, look at these when the restaurants are open: at closed places it ignores the budget ("beef burgers under 800" shows a burger for Rs. 850), and the reply may name only one of the matching dishes. A started, untested fix is in `git stash` on this laptop.
- Chatbot: after about 15 quick requests in one minute both AIs refused, probably because of the free limits. One message needs two requests, so do not send many messages quickly in the demo.
- Late at night the budget page finds nothing, because it skips closed restaurants. Do the demo when the sample restaurants are open (1 PM to 11 PM).
- Burger Adda has a "Chicken karahi" without a course, so budget suggestions skip it.
- Grub Shack has no cuisines, so the cuisine filter does not find it.
- Search guesses similar words when nothing exact is found, and a guess can be wrong: "stake" finds "shake".
- The app loads all restaurants and menus at once. With hundreds of restaurants, opening it would get slow. Look at this with offline browsing.
- Supabase's own email service sends only 2 emails per hour, and only to the project team. Before the demo: connect a separate email service (custom SMTP), and check that Confirm email is on.
- On the day of the demo: run `supabase/seed.sql` again, so the sample deals are active and the price dates are fresh.
- Still to choose: the font. Still to get: real SB Special discount codes from restaurants.
- With reviews: add the rating filter, and sort "Popular restaurants" by rating. For now it shows the first six by name.

## Commit rule

- Do not add a `Co-Authored-By: Claude` line to commit messages, or a "Generated with Claude Code" line to pull requests. GitHub shows co-authors as contributors.
- Check before pushing: `git log origin/main..HEAD --grep="Co-Authored-By"` should show nothing.
- Do not push without asking.
