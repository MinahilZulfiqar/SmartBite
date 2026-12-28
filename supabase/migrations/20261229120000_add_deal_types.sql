-- Adds a type to every deal, so the app can filter them.
--   restaurant = a normal deal from the restaurant
--   sb_special = only for SmartBite users
--   bank_card  = a discount when you pay with a bank's card
--
-- Existing deals become "restaurant". The security rules stay the same.

alter table public.deals
  add column deal_type text not null default 'restaurant'
    check (deal_type in ('restaurant', 'sb_special', 'bank_card')),
  add column bank_name text
    check (char_length(trim(bank_name)) between 1 and 60),
  -- Bank card deals must name the bank. Other deals must not.
  add constraint deals_bank_name_matches_type
    check ((deal_type = 'bank_card') = (bank_name is not null));

-- Tells the Supabase API about the new columns straight away
notify pgrst, 'reload schema';
