-- Run once in the Supabase SQL Editor. It repairs clear mistakes in the menu data.
-- No price is changed. Running it twice does no harm.

begin;

-- Desi Oven: They come with the platter and are no meal
update public.menu_items d set course = 'side'
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'Desi Oven'
  and d.name in ('HALWA', 'PURi', 'TARKARI');

-- Desi Oven: The two portions were swapped
update public.menu_items d set portion = 'full'
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'Desi Oven'
  and d.name in ('Chicken Biryani Full');

-- Desi Oven
update public.menu_items d set portion = 'half'
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'Desi Oven'
  and d.name in ('Chicken Biryani Half');

-- Desi Oven: Like the other full karahis
update public.menu_items d set serves = 4
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'Desi Oven'
  and d.name in ('SPECIAL MUTTON WHITE KARAHI')
  and d.portion = 'full';

-- Desi Oven: Spelling
update public.menu_items d set name = 'SPECIAL CHICKEN WHITE KARAHI'
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'Desi Oven'
  and d.name in ('SPECIAL CHICKEN WHITE KARAH');

-- Java Restaurant: Drinks were saved as sides
update public.menu_items d set course = 'drink'
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'Java Restaurant'
  and d.name in ('1.5 Litre', '500 ML Drink', 'Drinking Water', 'Fresh Lime', 'Jumbo', 'Mint Margretta', 'Regular Drink', 'TinPack');

-- Cheesy Spot: A topping, so it has no course
update public.menu_items d set course = null
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'Cheesy Spot'
  and d.name in ('Extra Sausage');

-- Lumen: Sweet pizzas
update public.menu_items d set course = 'dessert'
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'Lumen'
  and d.name in ('Peanut Butter, Nutella & Banana Pizza', 'Tiramisu Dessert Pizza');

-- SIKOMORO
update public.menu_items d set serves = 2
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'SIKOMORO'
  and d.name in ('LEBANESE MIXED GRILL (For Two)');

-- FOUR: The old name had "burger" in it, so they were shown as burgers
update public.menu_items d set section = 'Meal deals'
from public.menus m join public.restaurants r on r.id = m.restaurant_id
where d.menu_id = m.id and r.name = 'FOUR'
  and d.name in ('Fries + Fizz Drinks', 'Fries + Mint Margarita', 'Fries + Soda');

-- One spelling for each cuisine, or the filter shows "Pizza" and "pizza"
update public.restaurants set cuisines = array['Pizza', 'Pasta', 'Sandwiches'] where name = 'Cheesy Spot';
update public.restaurants set cuisines = array['Pakistani', 'BBQ'] where name = 'Desi Oven';
update public.restaurants set cuisines = array['Burgers', 'Pizza', 'Wings', 'Calzones', 'Wraps'] where name = 'FOUR';
update public.restaurants set cuisines = array['Fast Food', 'Burgers'] where name = 'GRUB SHACK';
update public.restaurants set cuisines = array['Pakistani', 'Karahi', 'BBQ'] where name = 'Java Restaurant';
update public.restaurants set cuisines = array['Burgers', 'Wings', 'Wraps'] where name = 'Johnny and jugnu';
update public.restaurants set cuisines = array['Breakfast', 'Burgers', 'Sandwiches', 'Pizza', 'Pasta'] where name = 'Lumen';
update public.restaurants set cuisines = array['Italian', 'French'] where name = 'SIKOMORO';

commit;
