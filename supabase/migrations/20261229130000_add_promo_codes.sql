-- SB Special deals are discount codes that restaurants give to SmartBite.
-- People type the code on the restaurant's own website when they order.
-- Everyone can see the code, also guests.

alter table public.deals
  add column promo_code text
    check (char_length(trim(promo_code)) between 1 and 40);

-- The sample SB Special deal has no code yet, so the rule below would fail
update public.deals
set promo_code = 'SAMPLE-BROWNIE'
where id = 'd0000000-0000-4000-8000-000000000004';

-- SB Special deals must have a code. Other deals must not.
alter table public.deals
  add constraint deals_promo_code_matches_type
    check ((deal_type = 'sb_special') = (promo_code is not null));

-- Tells the Supabase API about the new column straight away
notify pgrst, 'reload schema';
