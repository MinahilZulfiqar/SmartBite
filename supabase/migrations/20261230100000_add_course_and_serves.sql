-- Adds two fields to dishes, for the budget suggestions:
--   course = what kind of dish it is, so a meal can have a main and a drink
--   serves = how many people one portion is enough for

alter table public.menu_items
  -- Empty means "not chosen yet". Dishes that are already saved stay empty,
  -- because guessing "main" would be wrong for a drink. The dish form always
  -- asks for it.
  add column course text
    check (course in ('main', 'side', 'drink', 'dessert')),
  add column serves integer not null default 1
    check (serves between 1 and 50);

-- The portion "Serves 2" already tells us the number of people.
update public.menu_items
set serves = 2
where portion = 'serves_2';
