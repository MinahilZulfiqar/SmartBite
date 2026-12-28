-- SmartBite SAMPLE data for the demo. Everything here is made up.
-- Run it after the migration file.
--
-- Safe to run again: rows have fixed ids, so they are updated, not repeated.
-- Running it again also resets the sample rows and refreshes their dates, so
-- active deals stay active. Any edits made to sample rows will be lost.
--
-- To remove all sample data before the final submission (this also removes
-- its menus, links, deals, reviews and favourites):
--   delete from public.restaurants where is_sample;


-- ============================================================
-- Restaurants: 4 published, 1 draft
-- ============================================================
-- Phone numbers use 0000 so they cannot belong to a real place.
-- Map points are only roughly in the right area.
-- A closing time earlier than the opening time means "after midnight".

insert into public.restaurants (
  id, name, description, category, cuisines, area, address, phone,
  location, opening_hours, status, is_sample
)
select
  v.id::uuid, v.name, v.description, v.category, v.cuisines::text[], v.area,
  v.address, v.phone,
  extensions.st_point(v.longitude, v.latitude)::extensions.geography,
  -- Same hours every day, to keep the sample simple
  (
    select jsonb_object_agg(day, jsonb_build_object('open', v.opens, 'close', v.closes))
    from unnest(array['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']) as day
  ),
  v.status, true
from (values
  ('a0000000-0000-4000-8000-000000000001', 'Lahori Dera (Sample)',
   'Karahi, BBQ and fresh naan in a family setting.',
   'desi', '{Pakistani,Mughlai,BBQ}', 'Fort Road', 'Sample address, Fort Road, Lahore',
   '+92 42 0000 0001', 74.310, 31.589, '12:00', '23:30', 'published'),
  ('a0000000-0000-4000-8000-000000000002', 'Burger Adda (Sample)',
   'Burgers, broast and loaded fries.',
   'fast_food', '{Burgers,Fried Chicken}', 'Johar Town', 'Sample address, Johar Town, Lahore',
   '+92 42 0000 0002', 74.273, 31.470, '12:00', '01:00', 'published'),
  ('a0000000-0000-4000-8000-000000000003', 'The Olive Plate (Sample)',
   'Pasta, steaks and salads.',
   'continental', '{Italian,Steaks}', 'Gulberg', 'Sample address, MM Alam Road, Gulberg, Lahore',
   '+92 42 0000 0003', 74.351, 31.511, '13:00', '23:00', 'published'),
  ('a0000000-0000-4000-8000-000000000004', 'Chai and Bean (Sample)',
   'Coffee, chai, breakfast and desserts.',
   'coffee_shop', '{Coffee,Breakfast,Desserts}', 'DHA Phase 5', 'Sample address, DHA Phase 5, Lahore',
   '+92 42 0000 0004', 74.409, 31.462, '08:00', '23:30', 'published'),
  -- Draft: only admins can see this one
  ('a0000000-0000-4000-8000-000000000005', 'Nashta Ghar (Sample)',
   'Traditional Lahori breakfast.',
   'desi', '{Pakistani,Breakfast}', 'Model Town', 'Sample address, Model Town, Lahore',
   '+92 42 0000 0005', 74.325, 31.484, '06:00', '14:00', 'draft')
) as v (
  id, name, description, category, cuisines, area, address, phone,
  longitude, latitude, opens, closes, status
)
on conflict (id) do update set
  name = excluded.name,
  description = excluded.description,
  category = excluded.category,
  cuisines = excluded.cuisines,
  area = excluded.area,
  address = excluded.address,
  phone = excluded.phone,
  location = excluded.location,
  opening_hours = excluded.opening_hours,
  status = excluded.status,
  is_sample = excluded.is_sample;


-- ============================================================
-- Links: Burger Adda has no booking link, so the app shows "Call to Book"
-- ============================================================

insert into public.restaurant_links (restaurant_id, link_type, label, url)
values
  ('a0000000-0000-4000-8000-000000000001', 'order', 'Restaurant website', 'https://example.com/lahori-dera/order'),
  ('a0000000-0000-4000-8000-000000000001', 'order', 'Delivery app', 'https://example.com/delivery/lahori-dera'),
  ('a0000000-0000-4000-8000-000000000001', 'booking', 'Book a table', 'https://example.com/lahori-dera/book'),
  ('a0000000-0000-4000-8000-000000000002', 'order', 'Restaurant website', 'https://example.com/burger-adda/order'),
  ('a0000000-0000-4000-8000-000000000002', 'order', 'Delivery app', 'https://example.com/delivery/burger-adda'),
  ('a0000000-0000-4000-8000-000000000003', 'order', 'Restaurant website', 'https://example.com/olive-plate/order'),
  ('a0000000-0000-4000-8000-000000000003', 'booking', 'Book a table', 'https://example.com/olive-plate/book'),
  ('a0000000-0000-4000-8000-000000000004', 'order', 'Restaurant website', 'https://example.com/chai-and-bean/order'),
  ('a0000000-0000-4000-8000-000000000004', 'order', 'Delivery app', 'https://example.com/delivery/chai-and-bean'),
  ('a0000000-0000-4000-8000-000000000004', 'booking', 'Book a table', 'https://example.com/chai-and-bean/book'),
  ('a0000000-0000-4000-8000-000000000005', 'order', 'Delivery app', 'https://example.com/delivery/nashta-ghar'),
  ('a0000000-0000-4000-8000-000000000005', 'booking', 'Book a table', 'https://example.com/nashta-ghar/book')
on conflict (restaurant_id, link_type, url) do update set label = excluded.label;


-- ============================================================
-- Menus: one per restaurant
-- ============================================================

insert into public.menus (id, restaurant_id, name)
values
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Main menu'),
  ('b0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000002', 'Main menu'),
  ('b0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000003', 'Main menu'),
  ('b0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000004', 'Main menu'),
  ('b0000000-0000-4000-8000-000000000005', 'a0000000-0000-4000-8000-000000000005', 'Main menu')
on conflict (id) do update set name = excluded.name;


-- ============================================================
-- Dishes: 15 per restaurant
-- ============================================================
-- Last column = how many days ago the price was checked:
--   30 or less = Verified, more than 30 = Verification Due, null = Unverified

insert into public.menu_items (
  id, menu_id, section, name, portion, price, price_verified_at
)
select
  -- The same menu, dish and portion always give the same id. This is what
  -- stops duplicates when the file runs again.
  md5('sample-' || v.menu_no || '-' || v.name || '-' || v.portion)::uuid,
  ('b0000000-0000-4000-8000-00000000000' || v.menu_no)::uuid,
  v.section, v.name, v.portion, v.price,
  now() - make_interval(days => v.checked_days_ago)
from (values
  -- 1. Lahori Dera (Desi)
  (1, 'Karahi', 'Chicken Karahi', 'half', 1250, 3),
  (1, 'Karahi', 'Chicken Karahi', 'full', 2350, 3),
  (1, 'Karahi', 'Mutton Karahi', 'half', 2300, 3),
  (1, 'Karahi', 'Mutton Karahi', 'full', 4400, 3),
  (1, 'Handi', 'Chicken Handi', 'full', 2450, 5),
  (1, 'BBQ', 'Seekh Kabab', 'full', 850, 5),
  (1, 'BBQ', 'Chicken Tikka', 'full', 550, 5),
  (1, 'BBQ', 'Malai Boti', 'full', 950, 45),
  (1, 'BBQ', 'Family BBQ Platter', 'serves_2', 2600, 45),
  (1, 'Fish', 'Lahori Fried Fish', 'per_kg', 2200, 45),
  (1, 'Rice', 'Chicken Biryani', 'full', 480, 5),
  (1, 'Sides', 'Daal Makhni', 'full', 650, null),
  (1, 'Bread', 'Roghni Naan', 'full', 90, 5),
  (1, 'Dessert', 'Kheer', 'full', 280, null),
  (1, 'Drinks', 'Sweet Lassi', 'full', 260, 5),

  -- 2. Burger Adda (Fast Food)
  (2, 'Burgers', 'Zinger Burger', 'full', 620, 2),
  (2, 'Burgers', 'Double Zinger Burger', 'full', 890, 2),
  (2, 'Burgers', 'Beef Smash Burger', 'full', 850, 2),
  (2, 'Burgers', 'Grilled Chicken Burger', 'full', 720, 2),
  (2, 'Burgers', 'Chicken Patty Burger', 'full', 390, 2),
  (2, 'Chicken', 'Chicken Broast', 'half', 1150, 10),
  (2, 'Chicken', 'Chicken Broast', 'full', 2150, 10),
  (2, 'Chicken', 'Hot Wings', 'full', 580, 10),
  (2, 'Wraps', 'Chicken Shawarma', 'full', 350, 60),
  (2, 'Wraps', 'Zinger Wrap', 'full', 560, 60),
  (2, 'Fries', 'Masala Fries', 'full', 280, 10),
  (2, 'Fries', 'Loaded Fries', 'full', 650, null),
  (2, 'Deals', 'Burger Sharing Box', 'serves_2', 1690, 60),
  (2, 'Drinks', 'Mint Margarita', 'full', 290, null),
  (2, 'Drinks', 'Soft Drink', 'full', 130, 10),

  -- 3. The Olive Plate (Continental)
  (3, 'Starters', 'Garlic Bread', 'full', 550, 7),
  (3, 'Starters', 'Dynamite Prawns', 'full', 1690, 7),
  (3, 'Starters', 'Cream of Mushroom Soup', 'full', 690, 7),
  (3, 'Salads', 'Chicken Caesar Salad', 'full', 1190, 7),
  (3, 'Pasta', 'Fettuccine Alfredo', 'half', 990, 7),
  (3, 'Pasta', 'Fettuccine Alfredo', 'full', 1690, 7),
  (3, 'Pasta', 'Penne Arrabbiata', 'full', 1490, 40),
  (3, 'Pasta', 'Beef Lasagne', 'full', 1850, 40),
  (3, 'Mains', 'Tarragon Chicken', 'full', 1890, 7),
  (3, 'Mains', 'Beef Tenderloin Steak', 'full', 3290, 7),
  (3, 'Mains', 'Grilled Fish with Lemon Butter', 'full', 2450, 40),
  (3, 'Mains', 'Mixed Grill Platter', 'serves_2', 4890, null),
  (3, 'Dessert', 'Molten Lava Cake', 'full', 890, 7),
  (3, 'Dessert', 'Tiramisu', 'full', 990, null),
  (3, 'Drinks', 'Fresh Lemonade', 'full', 490, 7),

  -- 4. Chai and Bean (Coffee Shop)
  (4, 'Coffee', 'Espresso', 'full', 420, 1),
  (4, 'Coffee', 'Cappuccino', 'full', 650, 1),
  (4, 'Coffee', 'Cafe Latte', 'full', 690, 1),
  (4, 'Coffee', 'Spanish Latte', 'full', 820, 1),
  (4, 'Coffee', 'Iced Americano', 'full', 620, 1),
  (4, 'Tea', 'Karak Chai', 'full', 250, 1),
  (4, 'Tea', 'Kashmiri Chai', 'full', 380, 35),
  (4, 'Drinks', 'Hot Chocolate', 'full', 750, 35),
  (4, 'Breakfast', 'Cheese Omelette', 'full', 690, 15),
  (4, 'Breakfast', 'Breakfast Platter', 'serves_2', 2190, 15),
  (4, 'Sandwiches', 'Club Sandwich', 'half', 590, 15),
  (4, 'Sandwiches', 'Club Sandwich', 'full', 990, 15),
  (4, 'Bakery', 'Butter Croissant', 'full', 450, null),
  (4, 'Dessert', 'Chocolate Brownie', 'full', 480, 35),
  (4, 'Dessert', 'Lotus Cheesecake', 'full', 890, null),

  -- 5. Nashta Ghar (Desi, draft). Mostly unverified, like a new entry.
  (5, 'Nashta', 'Halwa Puri', 'full', 320, 4),
  (5, 'Nashta', 'Halwa Puri Thali', 'serves_2', 620, 4),
  (5, 'Nashta', 'Extra Halwa', 'per_kg', 900, null),
  (5, 'Curry', 'Beef Nihari', 'half', 480, 4),
  (5, 'Curry', 'Beef Nihari', 'full', 850, 4),
  (5, 'Curry', 'Beef Paye', 'full', 780, null),
  (5, 'Curry', 'Murgh Chanay', 'half', 260, null),
  (5, 'Curry', 'Murgh Chanay', 'full', 450, null),
  (5, 'Curry', 'Lahori Chanay', 'full', 280, 50),
  (5, 'Eggs', 'Desi Omelette', 'full', 180, null),
  (5, 'Bread', 'Aloo Paratha', 'full', 220, 50),
  (5, 'Bread', 'Plain Paratha', 'full', 90, null),
  (5, 'Bread', 'Khamiri Roti', 'full', 50, null),
  (5, 'Drinks', 'Doodh Patti', 'full', 150, null),
  (5, 'Drinks', 'Salted Lassi', 'full', 220, null)
) as v (menu_no, section, name, portion, price, checked_days_ago)
on conflict (id) do update set
  menu_id = excluded.menu_id,
  section = excluded.section,
  name = excluded.name,
  portion = excluded.portion,
  price = excluded.price,
  price_verified_at = excluded.price_verified_at;


-- ============================================================
-- Deals: 4 active (2 normal, 1 SB special, 1 bank card), 1 expired
-- ============================================================
-- Dates are counted from today, so this stays true each time the file runs.

insert into public.deals (
  id, restaurant_id, title, description, discount_percent, deal_type,
  bank_name, promo_code, starts_on, ends_on
)
values
  ('d0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001',
   'Weekday Dinner Deal', 'Sample deal. Monday to Thursday, dine-in only.',
   20, 'restaurant', null, null, current_date - 7, current_date + 60),
  ('d0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000002',
   'Buy 1 Get 1 Zinger', 'Sample deal. One free Zinger Burger with each one you buy.',
   null, 'restaurant', null, null, current_date - 3, current_date + 30),
  ('d0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000003',
   'Pasta Week', 'Sample deal, already expired. Used to test that the app hides it.',
   25, 'restaurant', null, null, current_date - 40, current_date - 10),
  ('d0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000004',
   'Free Brownie with Coffee', 'Sample deal. One free Chocolate Brownie with any two coffees, online orders only.',
   null, 'sb_special', null, 'SAMPLE-BROWNIE', current_date - 5, current_date + 45),
  -- "Sample Bank" is made up, so we never show a false offer from a real bank
  ('d0000000-0000-4000-8000-000000000005', 'a0000000-0000-4000-8000-000000000003',
   'Weekend Card Discount', 'Sample deal. Saturday and Sunday, dine-in only.',
   15, 'bank_card', 'Sample Bank', null, current_date - 5, current_date + 50)
on conflict (id) do update set
  restaurant_id = excluded.restaurant_id,
  title = excluded.title,
  description = excluded.description,
  discount_percent = excluded.discount_percent,
  deal_type = excluded.deal_type,
  bank_name = excluded.bank_name,
  promo_code = excluded.promo_code,
  starts_on = excluded.starts_on,
  ends_on = excluded.ends_on;
