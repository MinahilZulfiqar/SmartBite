# SmartBite progress

Updated 30 December 2026. Keep this file under 60 lines. Finished details go at the end of `docs/history.md`. Claude reads that file only when I ask.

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

- Offline browsing (planned for after the demo) is built and installed on the phone. It still has to be checked there without internet.
- `flutter analyze` shows no issues and all 275 app tests and 20 function tests pass.
- Everything except offline browsing is on GitHub, and the newest chat function is live on Supabase.

## Next step

1. Finish the phone checks below.
2. Day 7: fix what the phone checks find, install the app on the phone, and practise the demo.

## Still to check on the phone

- Offline browsing: open the app with internet, close it, turn on flight mode and open it again. The restaurants and "You're offline. Prices last updated today." should show. Photos that you saw before should show too. Then try the chatbot, login, "Order Online" and admin.
- AI Assistant: a question with the internet off.
- AI Assistant and budget suggestions after 1 AM: the label "Closed now • opens 11:00 AM".
- Budget suggestions: a very low budget.
- Search "chicken" and "burger" in Explore, and scroll through the results.
- Compare: choose two restaurants, in the tab and from a restaurant page.
- With a real normal account: Profile should not show "Platform administration".
- "Call to Book". No sample restaurant has only a phone number, so only the tests cover it.

## Open problems

- Chatbot, look at these again when there are more restaurants: "what about biryani?", "500 each?" or "what drinks do they have?" can forget the question before.
- Chatbot: after about 15 quick requests in one minute both AIs refused, probably because of the free limits. One message needs two requests, so do not send many messages quickly in the demo.
- Burger Adda has a "Chicken karahi" without a course, so budget suggestions skip it.
- Grub Shack: no cuisines (the cuisine filter does not find it), no address and no phone. "Grub run" has 2 burgers and 2 drinks but serves 1. "Grub run" and "Grub box 2" have no price check date.
- Search guesses similar words when nothing exact is found, and a guess can be wrong: "stake" finds "shake".
- The app loads all restaurants and menus at once. With hundreds of restaurants, the first opening would get slow. Later openings show the saved data at once.
- Supabase's own email service sends only 2 emails per hour, and only to the project team. Before the demo: connect a separate email service (custom SMTP), and check that Confirm email is on.
- On the day of the demo: run `supabase/seed.sql` again, so the sample deals are active and the price dates are fresh.
- Still to choose: the font. Still to get: real SB Special discount codes from restaurants.
- With reviews: add the rating filter, and sort "Popular restaurants" by rating. For now it shows the first six by name.

## Commit rule

- Do not add a `Co-Authored-By: Claude` line to commit messages, or a "Generated with Claude Code" line to pull requests. GitHub shows co-authors as contributors.
- Check before pushing: `git log origin/main..HEAD --grep="Co-Authored-By"` should show nothing.
- Do not push without asking.
