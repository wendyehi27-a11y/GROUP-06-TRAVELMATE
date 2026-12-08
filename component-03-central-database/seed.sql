-- =====================================================================
-- TravelMate (Group 06) - seed.sql
-- Component 3: Central Database and Record Management (owner: Aminat Ajagbe)
-- Run AFTER schema.sql, ONCE:
--   Supabase > SQL Editor > New query > paste this whole file > Run.
--
-- SAMPLE DATA ONLY: fictional staff, suppliers and customers, example.com
-- emails, simulated prices in NGN, no real people and no real payments.
--
-- Part A - catalogue: staff, destinations, packages, departures, suppliers.
-- Part B - sample transactions: customers, enquiries, quotations, bookings,
--          payments, reservations, itineraries, support, scraped listings and
--          communication history, with at least one record in every status
--          from the brief so every dashboard and follow-up view has data.
--
-- If the sample data is already loaded, the file stops and changes nothing.
-- The whole file runs as one transaction: if any part fails, nothing is saved.
--
-- IMPORTANT: run this BEFORE Supabase database webhooks are connected to n8n,
-- otherwise these inserts would trigger real emails and Telegram alerts.
-- =====================================================================

begin;

-- Stop if this file has already been run
do $$
begin
  if exists (select 1 from staff where email = 'amina.bello@travelmate.example') then
    raise exception 'Sample data is already loaded. Nothing was changed.';
  end if;
end;
$$;


-- =====================================================================
-- PART A - Catalogue
-- =====================================================================

-- Staff (fictional)
insert into staff (full_name, email, role) values
  ('Amina Bello',  'amina.bello@travelmate.example',  'Admin'),
  ('Tunde Okafor', 'tunde.okafor@travelmate.example', 'Operations'),
  ('Grace Eze',    'grace.eze@travelmate.example',    'Support'),
  -- Staff records for the demo logins (Supabase Authentication > Users).
  -- Apps find the signed-in user's staff record by matching the login email.
  ('TravelMate Admin (demo login)', 'staff.admin@travelmate.example', 'Admin'),
  ('TravelMate Agent (demo login)', 'staff.demo@travelmate.example',  'Agent'),
  ('TravelMate Operations (demo login)', 'staff.operations@travelmate.example', 'Operations'),
  ('TravelMate Support (demo login)',    'staff.support@travelmate.example',    'Support')
on conflict (email) do nothing;

-- Destinations
insert into destinations
  (name, country, location, description, popular_attractions, available_experiences, travel_information, is_featured)
values
  ('Zanzibar', 'Tanzania', 'Indian Ocean island off the coast of East Africa',
   'A tropical island known for white-sand beaches, clear water and the historic Stone Town.',
   'Stone Town, Nungwi Beach, Prison Island, Jozani Forest',
   'Beach stay, spice farm tour, snorkelling, sunset dhow cruise',
   'Warm all year. Check passport and entry requirements before travelling.', true),
  ('Cape Town', 'South Africa', 'Western Cape, South Africa',
   'A coastal city with mountain views, vineyards, beaches and rich history.',
   'Table Mountain, Cape Point, V&A Waterfront, Robben Island',
   'City tour, cable car ride, winelands day trip, coastal drive',
   'Weather changes quickly, so pack layers. Check passport and entry requirements.', true),
  ('Marrakech', 'Morocco', 'Marrakech-Safi region, Morocco',
   'A vibrant city of markets, palaces and gardens at the foot of the Atlas Mountains.',
   'Jemaa el-Fnaa, Majorelle Garden, Bahia Palace, Atlas Mountains',
   'Medina walking tour, cooking class, desert day trip, hot air balloon option',
   'Dress modestly in the old city. Check passport and entry requirements.', true),
  ('Maasai Mara', 'Kenya', 'Narok County, Kenya',
   'A famous wildlife reserve known for game drives and big cats.',
   'Mara River, Maasai villages, savannah game viewing areas',
   'Game drives, guided bush walks, cultural village visit',
   'Wildlife viewing is best in the early morning and late afternoon.', true),
  ('Dubai', 'United Arab Emirates', 'Dubai, United Arab Emirates',
   'A modern city of skyscrapers, shopping, beaches and desert experiences.',
   'Burj Khalifa, Dubai Marina, Palm Jumeirah, the desert',
   'City tour, desert safari, marina cruise, shopping',
   'Check visa requirements for your passport before booking.', false)
on conflict (name) do nothing;

-- Packages (prices are simulated, in NGN)
insert into packages
  (name, destination_id, description, duration_days, price, accommodation_details,
   included_activities, exclusions, booking_conditions, is_popular, status)
select v.name, d.id, v.description, v.duration_days, v.price, v.accommodation,
       v.activities, v.exclusions, v.conditions, v.popular, 'Open'
from (values
  ('Zanzibar Beach Escape', 'Zanzibar',
   'Six relaxed days on Zanzibar with beach time, Stone Town and a spice farm visit.',
   6, 1450000, 'Beachfront hotel, breakfast included',
   'Stone Town tour, spice farm visit, sunset dhow cruise',
   'International flights, lunches and dinners, personal spending',
   'Sample terms: a deposit holds the space and the balance is recorded before departure.', true),
  ('Zanzibar Group Getaway', 'Zanzibar',
   'A five-day group trip with shared activities and a dedicated group leader contact.',
   5, 1250000, 'Shared twin rooms at a resort, breakfast included',
   'Island tour, snorkelling trip, group dinner',
   'International flights, personal spending',
   'Sample terms: minimum group size applies.', false),
  ('Cape Town Discovery', 'Cape Town',
   'Seven days exploring the city, mountain and coastline of Cape Town.',
   7, 2350000, 'City-centre hotel, breakfast included',
   'Table Mountain cable car, Cape Point day trip, winelands tour',
   'International flights, most meals, personal spending',
   'Sample terms: a deposit holds the space and the balance is recorded before departure.', true),
  ('Marrakech Medina and Atlas', 'Marrakech',
   'Five days of markets, palaces and a day in the Atlas Mountains.',
   5, 1200000, 'Traditional riad, breakfast included',
   'Medina walking tour, cooking class, Atlas Mountains day trip',
   'International flights, lunches and dinners, personal spending',
   'Sample terms: a deposit holds the space and the balance is recorded before departure.', true),
  ('Maasai Mara Safari', 'Maasai Mara',
   'Five days of guided game drives and a cultural village visit.',
   5, 1980000, 'Safari camp, full board',
   'Daily game drives, guided bush walk, Maasai village visit',
   'International flights, park fees if not listed, personal spending',
   'Sample terms: a deposit holds the space and the balance is recorded before departure.', true),
  ('Dubai City Break', 'Dubai',
   'A four-day city break with a desert safari and a marina cruise.',
   4, 1650000, 'Hotel near Dubai Marina, breakfast included',
   'City tour, desert safari, marina cruise',
   'International flights, visa fees, personal spending',
   'Sample terms: a deposit holds the space and the balance is recorded before departure.', false)
) as v(name, destination, description, duration_days, price, accommodation,
       activities, exclusions, conditions, popular)
join destinations d on d.name = v.destination;

-- Departures (dates and capacity)
insert into package_departures (package_id, start_date, end_date, capacity)
select p.id, v.start_date, v.end_date, v.capacity
from (values
  ('Zanzibar Beach Escape',      date '2027-01-15', date '2027-01-20', 12),
  ('Zanzibar Beach Escape',      date '2027-03-12', date '2027-03-17', 12),
  ('Zanzibar Group Getaway',     date '2027-02-05', date '2027-02-09', 20),
  ('Cape Town Discovery',        date '2027-02-19', date '2027-02-25', 10),
  ('Cape Town Discovery',        date '2027-04-09', date '2027-04-15', 10),
  ('Marrakech Medina and Atlas', date '2027-01-29', date '2027-02-02', 10),
  ('Maasai Mara Safari',         date '2027-02-12', date '2027-02-16', 8),
  ('Maasai Mara Safari',         date '2027-03-26', date '2027-03-30', 8),
  ('Dubai City Break',           date '2027-01-22', date '2027-01-25', 15)
) as v(pkg, start_date, end_date, capacity)
join packages p on p.name = v.pkg;

-- Suppliers (fictional, one per category)
insert into suppliers
  (name, contact_person, email, phone, category, location, services_offered)
values
  ('Palm Reef Hotel (sample)',          'Neema Joseph',   'reservations@palmreef.example',  '+000 000 0001', 'Accommodation',
   'Zanzibar, Tanzania',   'Beachfront rooms and breakfast'),
  ('Atlas Riad Collection (sample)',    'Youssef Amrani', 'bookings@atlasriad.example',     '+000 000 0002', 'Accommodation',
   'Marrakech, Morocco',   'Traditional riad rooms'),
  ('Savanna Transfers (sample)',        'Kevin Mwangi',   'dispatch@savannatransfers.example', '+000 000 0003', 'Transport',
   'Nairobi, Kenya',       'Airport pickups and safari vehicles'),
  ('Cape Coach Lines (sample)',         'Lindiwe Dube',   'hire@capecoach.example',         '+000 000 0004', 'Transport',
   'Cape Town, South Africa', 'Coach hire and airport transfers'),
  ('Mara Guides Collective (sample)',   'Daniel Kiprop',  'guides@maraguides.example',      '+000 000 0005', 'Tour Guide',
   'Narok, Kenya',         'Licensed safari guides'),
  ('Island Spice Tours (sample)',       'Asha Hamad',     'tours@islandspice.example',      '+000 000 0006', 'Activities',
   'Zanzibar, Tanzania',   'Spice farm and snorkelling tours'),
  ('Table Mountain Experiences (sample)', 'Pieter Naidoo', 'info@tmexperiences.example',    '+000 000 0007', 'Event or Attraction Provider',
   'Cape Town, South Africa', 'Cable car and attraction tickets'),
  ('Travel Cover Desk (sample)',        'Sade Adeyemi',   'cover@travelcover.example',      '+000 000 0008', 'Other Travel Services',
   'Lagos, Nigeria',       'Travel insurance and visa support');


-- =====================================================================
-- PART B - Sample transactions
-- =====================================================================
do $$
declare
  -- staff
  s_admin   bigint;  s_ops bigint;  s_support bigint;
  -- customers
  c_chiamaka bigint; c_ibrahim bigint; c_funke  bigint; c_emeka   bigint;
  c_halima   bigint; c_tolu    bigint; c_ngozi  bigint; c_yusuf   bigint;
  c_blessing bigint; c_kelechi bigint; c_aisha  bigint;
  -- catalogue
  d_zanzibar bigint; d_capetown bigint; d_marrakech bigint; d_mara bigint; d_dubai bigint;
  dep_capetown bigint; dep_zgroup bigint; dep_mara bigint; dep_marrakech bigint; dep_dubai bigint;
  -- suppliers
  sp_palmreef bigint; sp_riad bigint; sp_savanna bigint; sp_capecoach bigint;
  sp_maraguides bigint; sp_spice bigint; sp_tablemtn bigint;
  -- enquiries, quotations, group, bookings, itineraries
  e_chiamaka bigint; e_halima bigint; e_kelechi bigint; e_ibrahim bigint; e_ngozi bigint;
  e_yusuf_tour bigint; e_blessing bigint; e_aisha bigint; e_yusuf_transport bigint;
  e_funke bigint; e_tolu bigint;
  q_chiamaka bigint; q_halima bigint; q_kelechi bigint;
  g_zanzibar bigint;
  b_chiamaka_past bigint; b_chiamaka bigint; b_group bigint; b_funke bigint; b_emeka bigint;
  b_halima bigint; b_tolu bigint; b_kelechi bigint;
  i_id bigint;
  r_group_hotel bigint;
begin
  -- -------------------------------------------------------------------
  -- Look up staff, destinations, departures and suppliers from seed.sql
  -- -------------------------------------------------------------------
  select id into s_admin   from staff where email = 'amina.bello@travelmate.example';
  select id into s_ops     from staff where email = 'tunde.okafor@travelmate.example';
  select id into s_support from staff where email = 'grace.eze@travelmate.example';

  select id into d_zanzibar  from destinations where name = 'Zanzibar';
  select id into d_capetown  from destinations where name = 'Cape Town';
  select id into d_marrakech from destinations where name = 'Marrakech';
  select id into d_mara      from destinations where name = 'Maasai Mara';
  select id into d_dubai     from destinations where name = 'Dubai';

  select pd.id into dep_capetown  from package_departures pd join packages p on p.id = pd.package_id
   where p.name = 'Cape Town Discovery'        and pd.start_date = date '2027-02-19';
  select pd.id into dep_zgroup    from package_departures pd join packages p on p.id = pd.package_id
   where p.name = 'Zanzibar Group Getaway'     and pd.start_date = date '2027-02-05';
  select pd.id into dep_mara      from package_departures pd join packages p on p.id = pd.package_id
   where p.name = 'Maasai Mara Safari'         and pd.start_date = date '2027-02-12';
  select pd.id into dep_marrakech from package_departures pd join packages p on p.id = pd.package_id
   where p.name = 'Marrakech Medina and Atlas' and pd.start_date = date '2027-01-29';
  select pd.id into dep_dubai     from package_departures pd join packages p on p.id = pd.package_id
   where p.name = 'Dubai City Break'           and pd.start_date = date '2027-01-22';

  if s_admin is null or d_capetown is null or dep_capetown is null or dep_zgroup is null then
    raise exception 'Catalogue data from seed.sql is missing. Run schema.sql and seed.sql first.';
  end if;

  select id into sp_palmreef   from suppliers where name = 'Palm Reef Hotel (sample)';
  select id into sp_riad       from suppliers where name = 'Atlas Riad Collection (sample)';
  select id into sp_savanna    from suppliers where name = 'Savanna Transfers (sample)';
  select id into sp_capecoach  from suppliers where name = 'Cape Coach Lines (sample)';
  select id into sp_maraguides from suppliers where name = 'Mara Guides Collective (sample)';
  select id into sp_spice      from suppliers where name = 'Island Spice Tours (sample)';
  select id into sp_tablemtn   from suppliers where name = 'Table Mountain Experiences (sample)';

  -- -------------------------------------------------------------------
  -- 1. Customers (11, fictional)
  -- -------------------------------------------------------------------
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Chiamaka Obi', 'chiamaka.obi@example.com', '+234 800 000 0101', 'City breaks, mountain views, 4-star hotels', now() - interval '150 days')
    returning id into c_chiamaka;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Ibrahim Musa', 'ibrahim.musa@example.com', '+234 800 000 0102', 'Group trips with colleagues, beach destinations', now() - interval '60 days')
    returning id into c_ibrahim;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Funke Adeyemi', 'funke.adeyemi@example.com', '+234 800 000 0103', 'Wildlife and safari, full board', now() - interval '45 days')
    returning id into c_funke;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Emeka Nwosu', 'emeka.nwosu@example.com', '+234 800 000 0104', 'Culture and food tours', now() - interval '40 days')
    returning id into c_emeka;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Halima Sani', 'halima.sani@example.com', '+234 800 000 0105', 'Short city breaks, shopping', now() - interval '20 days')
    returning id into c_halima;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Tolu Bakare', 'tolu.bakare@example.com', '+234 800 000 0106', 'Beach holidays, quiet resorts', now() - interval '90 days')
    returning id into c_tolu;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Ngozi Eze', 'ngozi.eze@example.com', '+234 800 000 0107', null, now() - interval '2 days')
    returning id into c_ngozi;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Yusuf Danjuma', 'yusuf.danjuma@example.com', '+234 800 000 0108', 'Guided tours, budget-conscious', now() - interval '35 days')
    returning id into c_yusuf;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Blessing Okon', 'blessing.okon@example.com', '+234 800 000 0109', 'Markets, riads, cooking classes', now() - interval '25 days')
    returning id into c_blessing;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Kelechi Ude', 'kelechi.ude@example.com', '+234 800 000 0110', 'Self-planned trips, needs transport and hotels only', now() - interval '18 days')
    returning id into c_kelechi;
  insert into customers (full_name, email, phone, travel_preferences, created_at) values
    ('Aisha Lawal', 'aisha.lawal@example.com', '+234 800 000 0111', 'Boutique accommodation', now() - interval '6 days')
    returning id into c_aisha;

  -- -------------------------------------------------------------------
  -- 2. Enquiries: every category and every status from the brief
  -- -------------------------------------------------------------------
  insert into enquiries (customer_id, category, destination_id, preferred_destination, package_id,
                         preferred_start_date, preferred_end_date, number_of_travellers, budget,
                         accommodation_preferences, additional_requirements, status,
                         assigned_staff_id, enquiry_date, last_staff_response_at)
  select c_chiamaka, 'Holiday Package', d_capetown, 'Cape Town', pd.package_id,
         date '2027-02-19', date '2027-02-25', 2, 5000000, 'Double room, city centre',
         'Would like the winelands tour', 'Under Review', s_admin,
         now() - interval '30 days', now() - interval '29 days'
    from package_departures pd where pd.id = dep_capetown
  returning id into e_chiamaka;

  insert into enquiries (customer_id, category, destination_id, preferred_destination, package_id,
                         preferred_start_date, number_of_travellers, budget, status,
                         assigned_staff_id, enquiry_date, last_staff_response_at)
  select c_halima, 'Holiday Package', d_dubai, 'Dubai', pd.package_id,
         date '2027-01-22', 1, 2000000, 'Under Review', s_admin,
         now() - interval '15 days', now() - interval '14 days'
    from package_departures pd where pd.id = dep_dubai
  returning id into e_halima;

  insert into enquiries (customer_id, category, destination_id, preferred_destination,
                         preferred_start_date, preferred_end_date, number_of_travellers, budget,
                         accommodation_preferences, additional_requirements, status,
                         assigned_staff_id, enquiry_date, last_staff_response_at)
  values (c_kelechi, 'Customised Travel', d_capetown, 'Cape Town',
          date '2027-04-20', date '2027-04-24', 3, 1500000, 'Self-catering apartment',
          'Needs airport transfers and a car with driver for 2 days', 'Under Review', s_ops,
          now() - interval '12 days', now() - interval '11 days')
  returning id into e_kelechi;

  insert into enquiries (customer_id, category, destination_id, preferred_destination, package_id,
                         preferred_start_date, number_of_travellers, budget, additional_requirements,
                         status, assigned_staff_id, enquiry_date, last_staff_response_at)
  select c_ibrahim, 'Group Trip', d_zanzibar, 'Zanzibar', pd.package_id,
         date '2027-02-05', 6, 8000000, 'Team retreat for 6 colleagues',
         'Converted to Booking', s_ops, now() - interval '55 days', now() - interval '54 days'
    from package_departures pd where pd.id = dep_zgroup
  returning id into e_ibrahim;

  -- New, no response for 2 days -> appears in v_enquiries_needing_followup
  insert into enquiries (customer_id, category, preferred_destination, number_of_travellers, budget,
                         additional_requirements, status, enquiry_date)
  values (c_ngozi, 'General Travel Enquiry', 'Not sure yet - somewhere warm', 2, 3000000,
          'First trip abroad, would like advice on visas', 'New', now() - interval '2 days')
  returning id into e_ngozi;

  insert into enquiries (customer_id, category, destination_id, preferred_destination,
                         preferred_start_date, number_of_travellers, budget, status,
                         assigned_staff_id, enquiry_date, last_staff_response_at)
  values (c_yusuf, 'Guided Tour', d_mara, 'Maasai Mara', date '2027-03-26', 1, 1200000,
          'Closed', s_ops, now() - interval '34 days', now() - interval '33 days')
  returning id into e_yusuf_tour;

  insert into enquiries (customer_id, category, destination_id, preferred_destination,
                         preferred_start_date, number_of_travellers, budget, status,
                         assigned_staff_id, enquiry_date, last_staff_response_at)
  values (c_blessing, 'Holiday Package', d_marrakech, 'Marrakech', date '2027-01-29', 2, 2600000,
          'Quotation Sent', s_admin, now() - interval '24 days', now() - interval '5 days')
  returning id into e_blessing;

  insert into enquiries (customer_id, category, destination_id, preferred_destination,
                         preferred_start_date, preferred_end_date, number_of_travellers, budget,
                         accommodation_preferences, status, assigned_staff_id, enquiry_date,
                         last_staff_response_at)
  values (c_aisha, 'Accommodation', d_zanzibar, 'Zanzibar', date '2027-03-12', date '2027-03-17',
          2, 1800000, 'Boutique hotel near Stone Town', 'Quotation Sent', s_admin,
          now() - interval '6 days', now() - interval '4 days')
  returning id into e_aisha;

  -- Stuck in Quotation Preparation for 3 days -> "Quotation overdue" follow-up
  insert into enquiries (customer_id, category, destination_id, preferred_destination,
                         preferred_start_date, number_of_travellers, budget, additional_requirements,
                         status, assigned_staff_id, enquiry_date, last_staff_response_at, updated_at)
  values (c_yusuf, 'Transport', d_mara, 'Maasai Mara', date '2027-03-26', 1, 400000,
          'Airport pickup from Nairobi and return', 'Quotation Preparation', s_ops,
          now() - interval '5 days', now() - interval '3 days', now() - interval '3 days')
  returning id into e_yusuf_transport;

  insert into enquiries (customer_id, category, destination_id, preferred_destination,
                         preferred_start_date, number_of_travellers, budget, status,
                         assigned_staff_id, enquiry_date, last_staff_response_at)
  values (c_funke, 'Holiday Package', d_zanzibar, 'Zanzibar', date '2027-03-12', 2, 3000000,
          'Additional Information Required', s_admin, now() - interval '8 days', now() - interval '7 days')
  returning id into e_funke;

  insert into enquiries (customer_id, category, destination_id, preferred_destination,
                         number_of_travellers, budget, status, assigned_staff_id, enquiry_date,
                         last_staff_response_at)
  values (c_tolu, 'Guided Tour', d_marrakech, 'Marrakech', 1, 1300000,
          'Under Review', s_admin, now() - interval '3 hours', now() - interval '1 hour')
  returning id into e_tolu;

  insert into enquiry_notes (enquiry_id, staff_id, note, created_at) values
    (e_funke,  s_admin, 'Asked customer to confirm travel dates and passport validity.', now() - interval '7 days'),
    (e_yusuf_transport, s_ops, 'Waiting for transfer rates from Savanna Transfers.', now() - interval '3 days'),
    (e_yusuf_tour, s_ops, 'Customer said the quote was above budget. Enquiry closed.', now() - interval '20 days'),
    (e_chiamaka, s_admin, 'Customer prefers the February departure.', now() - interval '29 days');

  -- -------------------------------------------------------------------
  -- 3. Quotations: every status from the brief
  -- -------------------------------------------------------------------
  insert into quotations (enquiry_id, customer_id, destination_id, package_id, departure_id,
                          number_of_travellers, selected_services, accommodation_cost,
                          transport_cost, activity_cost, other_charges, valid_until, status,
                          sent_at, created_by, created_at)
  select e_chiamaka, c_chiamaka, d_capetown, pd.package_id, pd.id, 2,
         'Cape Town Discovery package for 2, city-centre hotel, winelands tour',
         2800000, 900000, 800000, 200000, current_date + 14, 'Accepted',
         now() - interval '28 days', s_admin, now() - interval '28 days'
    from package_departures pd where pd.id = dep_capetown
  returning id into q_chiamaka;

  insert into quotations (enquiry_id, customer_id, destination_id, package_id, departure_id,
                          number_of_travellers, selected_services, accommodation_cost,
                          transport_cost, activity_cost, valid_until, status, sent_at,
                          created_by, created_at)
  select e_halima, c_halima, d_dubai, pd.package_id, pd.id, 1,
         'Dubai City Break for 1', 900000, 400000, 350000, current_date + 10, 'Accepted',
         now() - interval '13 days', s_admin, now() - interval '13 days'
    from package_departures pd where pd.id = dep_dubai
  returning id into q_halima;

  -- Customised trip with no package
  insert into quotations (enquiry_id, customer_id, destination_id, travel_start_date, travel_end_date,
                          number_of_travellers, selected_services, accommodation_cost,
                          transport_cost, other_charges, valid_until, status, sent_at,
                          created_by, created_at)
  values (e_kelechi, c_kelechi, d_capetown, date '2027-04-20', date '2027-04-24', 3,
          'Self-catering apartment 4 nights, airport transfers, car with driver 2 days',
          750000, 520000, 80000, current_date + 7, 'Accepted',
          now() - interval '10 days', s_ops, now() - interval '10 days')
  returning id into q_kelechi;

  insert into quotations (enquiry_id, customer_id, destination_id, travel_start_date, travel_end_date,
                          number_of_travellers, selected_services, accommodation_cost,
                          transport_cost, activity_cost, valid_until, status, sent_at,
                          created_by, created_at)
  values
    -- Rejected
    (e_yusuf_tour, c_yusuf, d_mara, date '2027-03-26', date '2027-03-30', 1,
     'Maasai Mara guided tour for 1', 900000, 450000, 380000, current_date - 15, 'Rejected',
     now() - interval '32 days', s_ops, now() - interval '32 days'),
    -- Expired (an earlier quote for Blessing that lapsed)
    (e_blessing, c_blessing, d_marrakech, date '2027-01-29', date '2027-02-02', 2,
     'Marrakech package for 2 (first version)', 1300000, 600000, 500000, current_date - 6, 'Expired',
     now() - interval '22 days', s_admin, now() - interval '22 days'),
    -- Awaiting Response, expires in 2 days -> appears in v_quotations_expiring
    (e_blessing, c_blessing, d_marrakech, date '2027-01-29', date '2027-02-02', 2,
     'Marrakech package for 2 (revised, cooking class added)', 1300000, 550000, 450000, current_date + 2,
     'Awaiting Response', now() - interval '5 days', s_admin, now() - interval '5 days'),
    -- Sent
    (e_aisha, c_aisha, d_zanzibar, date '2027-03-12', date '2027-03-17', 2,
     'Boutique hotel near Stone Town, 5 nights', 1450000, 0, 0, current_date + 10, 'Sent',
     now() - interval '4 days', s_admin, now() - interval '4 days'),
    -- Draft (still being prepared)
    (e_yusuf_transport, c_yusuf, d_mara, date '2027-03-26', date '2027-03-30', 1,
     'Nairobi airport pickup and return', 0, 380000, 0, null, 'Draft',
     null, s_ops, now() - interval '3 days');

  -- -------------------------------------------------------------------
  -- 4. Group trip (Zanzibar Group Getaway) with participants
  -- -------------------------------------------------------------------
  insert into group_trips (group_name, package_id, departure_id, group_leader_id,
                           number_of_travellers, status, leader_registration_complete,
                           leader_documents_complete, created_at)
  select 'Musa and colleagues team retreat', pd.package_id, pd.id, c_ibrahim, 6, 'Confirmed',
         true, true, now() - interval '50 days'
    from package_departures pd where pd.id = dep_zgroup
  returning id into g_zanzibar;

  insert into group_participants (group_trip_id, customer_id, full_name, email, phone,
                                  registration_complete, documents_complete) values
    (g_zanzibar, c_ibrahim, 'Ibrahim Musa',    'ibrahim.musa@example.com',   '+234 800 000 0102', true,  true),
    (g_zanzibar, null, 'Zainab Bello',    'zainab.bello@example.com',   '+234 800 000 0201', true,  true),
    (g_zanzibar, null, 'Segun Ajayi',     'segun.ajayi@example.com',    '+234 800 000 0202', true,  false),
    (g_zanzibar, null, 'Amaka Chukwu',    'amaka.chukwu@example.com',   '+234 800 000 0203', true,  true),
    (g_zanzibar, null, 'Bashir Abubakar', 'bashir.abubakar@example.com', null,               false, false),
    (g_zanzibar, null, 'Rita Etim',       'rita.etim@example.com',      '+234 800 000 0205', false, false);

  -- -------------------------------------------------------------------
  -- 5. Bookings: every status from the brief
  --    Accepted quotations go through convert_quotation_to_booking(),
  --    the same function the apps and n8n will use.
  -- -------------------------------------------------------------------
  select id into b_chiamaka from convert_quotation_to_booking(q_chiamaka);
  update bookings set status = 'Confirmed' where id = b_chiamaka;

  select id into b_halima from convert_quotation_to_booking(q_halima);   -- stays Pending

  select id into b_kelechi from convert_quotation_to_booking(q_kelechi);
  update bookings set status = 'Confirmed' where id = b_kelechi;

  -- Group booking (6 travellers on the group departure)
  insert into bookings (customer_id, package_id, departure_id, group_trip_id,
                        number_of_travellers, total_amount, status, created_at)
  select c_ibrahim, pd.package_id, pd.id, g_zanzibar, 6, 7500000, 'Confirmed', now() - interval '50 days'
    from package_departures pd where pd.id = dep_zgroup
  returning id into b_group;

  -- Awaiting Information
  insert into bookings (customer_id, package_id, departure_id, number_of_travellers, total_amount,
                        status, outstanding_information, created_at)
  select c_funke, pd.package_id, pd.id, 2, 3960000, 'Awaiting Information',
         'Passport copies for both travellers', now() - interval '40 days'
    from package_departures pd where pd.id = dep_mara
  returning id into b_funke;

  -- Cancelled (payment later refunded)
  insert into bookings (customer_id, package_id, departure_id, number_of_travellers, total_amount,
                        status, created_at)
  select c_emeka, pd.package_id, pd.id, 2, 2400000, 'Cancelled', now() - interval '38 days'
    from package_departures pd where pd.id = dep_marrakech
  returning id into b_emeka;

  -- Completed past trips (customised, no package departure)
  insert into bookings (customer_id, travel_start_date, travel_end_date, number_of_travellers,
                        total_amount, status, created_at)
  values (c_chiamaka, date '2026-08-10', date '2026-08-14', 1, 1800000, 'Completed',
          now() - interval '140 days')
  returning id into b_chiamaka_past;   -- Chiamaka becomes a repeat customer

  insert into bookings (customer_id, travel_start_date, travel_end_date, number_of_travellers,
                        total_amount, status, created_at)
  values (c_tolu, date '2026-10-05', date '2026-10-10', 2, 2900000, 'Completed',
          now() - interval '85 days')
  returning id into b_tolu;            -- no feedback request yet -> v_trips_needing_feedback

  -- -------------------------------------------------------------------
  -- 6. Payment entries: every payment status from the brief
  --    (payments rows were created automatically with each booking)
  -- -------------------------------------------------------------------
  -- Fully Paid (Chiamaka, Cape Town)
  insert into payment_entries (payment_id, entry_type, amount, payment_date, payment_reference,
                               method, verified, verified_by, verified_at)
  select p.id, 'Payment', v.amount, v.pdate, v.ref, 'Bank transfer', true, s_admin, now() - interval '20 days'
    from payments p,
         (values (2000000::numeric, current_date - 27, 'TRF-SAMPLE-1001'),
                 (2700000::numeric, current_date - 20, 'TRF-SAMPLE-1002')) as v(amount, pdate, ref)
   where p.booking_id = b_chiamaka;

  -- Fully Paid (both completed trips)
  insert into payment_entries (payment_id, amount, payment_date, payment_reference, method,
                               verified, verified_by, verified_at)
  select p.id, b.total_amount, b.travel_start_date - 30, 'TRF-SAMPLE-' || b.id, 'Bank transfer',
         true, s_admin, now() - interval '100 days'
    from payments p join bookings b on b.id = p.booking_id
   where p.booking_id in (b_chiamaka_past, b_tolu);

  -- Partially Paid (group deposit, Kelechi deposit)
  insert into payment_entries (payment_id, amount, payment_date, payment_reference, method,
                               verified, verified_by, verified_at)
  select p.id, v.amount, current_date - v.days_ago, v.ref, 'Bank transfer', true, s_admin, now()
    from payments p,
         (values (b_group,   3000000::numeric, 45, 'TRF-SAMPLE-2001'),
                 (b_kelechi,  675000::numeric,  8, 'TRF-SAMPLE-2002')) as v(bk, amount, days_ago, ref)
   where p.booking_id = v.bk;

  -- Awaiting Verification (Funke sent proof of payment, not yet checked)
  insert into payment_entries (payment_id, amount, payment_date, payment_reference, method,
                               verified, notes)
  select p.id, 1500000, current_date - 2, 'TRF-SAMPLE-3001', 'Bank transfer', false,
         'Customer emailed a transfer receipt. Finance to confirm.'
    from payments p where p.booking_id = b_funke;

  -- Refunded (Emeka paid a deposit, then cancelled)
  insert into payment_entries (payment_id, entry_type, amount, payment_date, payment_reference,
                               method, verified, verified_by, verified_at, notes)
  select p.id, v.etype, 600000, current_date - v.days_ago, v.ref, 'Bank transfer', true, s_admin, now(), v.note
    from payments p,
         (values ('Payment', 36, 'TRF-SAMPLE-4001', 'Deposit'),
                 ('Refund',  10, 'RFD-SAMPLE-4001', 'Deposit refunded after cancellation')) as v(etype, days_ago, ref, note)
   where p.booking_id = b_emeka;

  -- Halima: no entries -> Not Paid

  -- -------------------------------------------------------------------
  -- 7. Reservations: every reservation status from the brief
  -- -------------------------------------------------------------------
  insert into reservations (booking_id, supplier_id, service_required, reservation_date,
                            confirmation_reference, status, responsible_staff_id,
                            requested_at, confirmed_at) values
    (b_chiamaka, sp_capecoach, 'Airport transfers for 2, arrival and departure', date '2027-02-19',
     'CCL-SAMPLE-88', 'Confirmed', s_ops, now() - interval '19 days', now() - interval '17 days'),
    (b_chiamaka, sp_tablemtn, 'Table Mountain cable car tickets for 2', date '2027-02-21',
     'TME-SAMPLE-21', 'Confirmed', s_ops, now() - interval '19 days', now() - interval '18 days'),
    (b_group, sp_spice, 'Snorkelling trip and island tour for 6', date '2027-02-07',
     null, 'Awaiting Confirmation', s_ops, now() - interval '6 days', null),
    (b_funke, sp_savanna, 'Airport pickup in Nairobi and safari vehicle', date '2027-02-12',
     null, 'Not Requested', s_ops, null, null),
    (b_funke, sp_maraguides, 'Licensed guide for 5 days', date '2027-02-12',
     null, 'Rejected', s_ops, now() - interval '9 days', null),
    (b_emeka, sp_riad, 'Riad rooms for 2, 4 nights', date '2027-01-29',
     null, 'Cancelled', s_ops, now() - interval '35 days', null),
    (b_kelechi, sp_capecoach, 'Airport transfers and car with driver for 2 days', date '2027-04-20',
     null, 'Requested', s_ops, now() - interval '2 days', null);

  insert into reservations (booking_id, supplier_id, service_required, reservation_date, status,
                            responsible_staff_id, requested_at)
  values (b_group, sp_palmreef, 'Shared twin rooms for 6, 4 nights', date '2027-02-05', 'Requested',
          s_ops, now() - interval '3 days')
  returning id into r_group_hotel;

  -- -------------------------------------------------------------------
  -- 8. Itineraries (one complete, one partly done, one without daily plan)
  -- -------------------------------------------------------------------
  insert into itineraries (booking_id, destination_id, travel_start_date, travel_end_date,
                           accommodation, transport_information, tour_guide_details,
                           important_instructions, version, last_shared_at)
  select b.id, d_capetown, b.travel_start_date, b.travel_end_date,
         'City-centre hotel (sample), breakfast included',
         'Cape Coach Lines airport transfer on arrival and departure',
         'Local guide for the Cape Point day trip',
         'Carry a valid passport. Pack layers - weather changes quickly.', 2, now() - interval '10 days'
    from bookings b where b.id = b_chiamaka
  returning id into i_id;

  insert into itinerary_days (itinerary_id, day_number, day_date, title, activities, accommodation, transport_notes) values
    (i_id, 1, date '2027-02-19', 'Arrival',          'Airport pickup, hotel check-in, welcome dinner', 'City-centre hotel', 'Cape Coach Lines transfer'),
    (i_id, 2, date '2027-02-20', 'City tour',        'V&A Waterfront and city walking tour',           'City-centre hotel', 'Walking'),
    (i_id, 3, date '2027-02-21', 'Table Mountain',   'Cable car to Table Mountain, afternoon free',    'City-centre hotel', 'Shuttle to cable car'),
    (i_id, 4, date '2027-02-22', 'Cape Point',       'Cape Point day trip with guide',                 'City-centre hotel', 'Tour coach'),
    (i_id, 5, date '2027-02-23', 'Winelands',        'Winelands tour and tasting',                     'City-centre hotel', 'Tour coach'),
    (i_id, 6, date '2027-02-24', 'Free day',         'Free time for shopping or beach',                'City-centre hotel', null),
    (i_id, 7, date '2027-02-25', 'Departure',        'Check-out and airport transfer',                 null,                'Cape Coach Lines transfer');

  insert into itineraries (booking_id, destination_id, travel_start_date, travel_end_date,
                           accommodation, transport_information, important_instructions)
  select b.id, d_capetown, b.travel_start_date, b.travel_end_date,
         'Self-catering apartment (sample)', 'Airport transfers and car with driver - awaiting supplier confirmation',
         'Share flight numbers once booked.'
    from bookings b where b.id = b_kelechi
  returning id into i_id;

  insert into itinerary_days (itinerary_id, day_number, day_date, title, activities, transport_notes) values
    (i_id, 1, date '2027-04-20', 'Arrival', 'Airport pickup and apartment check-in', 'Cape Coach Lines transfer'),
    (i_id, 2, date '2027-04-21', 'Driver day 1', 'Coastal drive with driver', 'Car with driver');

  -- Group itinerary started but no daily plan yet -> counts as incomplete
  insert into itineraries (booking_id, group_trip_id, destination_id, travel_start_date, travel_end_date,
                           accommodation, important_instructions)
  select b.id, g_zanzibar, d_zanzibar, b.travel_start_date, b.travel_end_date,
         'Shared twin rooms at a resort (awaiting hotel confirmation)',
         'All participants must complete registration before 15 January 2027.'
    from bookings b where b.id = b_group;

  -- -------------------------------------------------------------------
  -- 9. Travel preparation items (outstanding customer requirements)
  -- -------------------------------------------------------------------
  insert into preparation_items (booking_id, item_type, description, is_resolved, resolved_at) values
    (b_group,    'Missing Registration Information', 'Bashir Abubakar and Rita Etim have not completed registration', false, null),
    (b_group,    'Outstanding Documents',            'Passport copies missing for 3 participants',                    false, null),
    (b_group,    'Unconfirmed Reservation',          'Palm Reef Hotel has not confirmed the group rooms',             false, null),
    (b_funke,    'Outstanding Documents',            'Passport copies for both travellers',                           false, null),
    (b_funke,    'Unconfirmed Reservation',          'Guide reservation was rejected - find another guide',           false, null),
    (b_kelechi,  'Incomplete Travel Instructions',   'Flight numbers not yet received',                               false, null),
    (b_chiamaka, 'Outstanding Documents',            'Passport copies received',                                      true,  now() - interval '15 days');

  -- -------------------------------------------------------------------
  -- 10. Customer support tickets and trip issues
  -- -------------------------------------------------------------------
  insert into support_tickets (customer_id, booking_id, category, description, priority,
                               assigned_staff_id, date_received, response, ai_summary,
                               resolution_status, resolved_at) values
    (c_chiamaka, b_chiamaka, 'Itinerary Question', 'Is the winelands tour on day 5 suitable for non-drinkers?',
     'Low', s_support, now() - interval '9 days', 'Yes, the tour includes juice tastings and a lunch stop.',
     'Customer asks whether the winelands tour suits non-drinkers.', 'Resolved', now() - interval '8 days'),
    (c_ibrahim, b_group, 'Travel Documentation', 'Two colleagues are unsure which documents they need for Zanzibar.',
     'High', s_support, now() - interval '3 days', null,
     'Group leader needs document guidance for two participants.', 'In Progress', null),
    (c_funke, b_funke, 'Travel Date Change', 'Can we move our safari to the March departure instead?',
     'Medium', s_support, now() - interval '1 day', null, null, 'Open', null),
    (c_emeka, b_emeka, 'Cancellation Request', 'Family emergency - please cancel our Marrakech trip.',
     'High', s_support, now() - interval '30 days', 'Booking cancelled and deposit refunded.',
     'Customer requests cancellation due to a family emergency.', 'Closed', now() - interval '10 days'),
    (c_tolu, b_tolu, 'Complaint', 'Our room was changed on arrival without notice.',
     'Urgent', s_support, now() - interval '48 days', 'Apologised and applied a goodwill upgrade for the remaining nights.',
     'Customer complains about an unannounced room change.', 'Resolved', now() - interval '47 days'),
    (c_ngozi, null, 'General Enquiry', 'Do you help with visa applications?',
     'Low', null, now() - interval '1 day', null, null, 'Open', null);

  insert into trip_issues (booking_id, issue_type, description, reported_by, reported_at,
                           status, resolution_notes, resolved_at) values
    (b_tolu, 'Accommodation Change', 'Hotel moved the customers to a different room type on arrival.',
     s_support, now() - interval '48 days', 'Resolved', 'Upgrade arranged with the hotel.', now() - interval '47 days'),
    (b_tolu, 'Transport Delay', 'Airport transfer arrived 90 minutes late.',
     s_ops, now() - interval '48 days', 'Resolved', 'Supplier warned; partial refund on transfer cost.', now() - interval '45 days'),
    (b_chiamaka_past, 'Cancelled Activity', 'Desert safari cancelled because of a sandstorm.',
     s_ops, now() - interval '105 days', 'Resolved', 'Rescheduled to the next day.', now() - interval '104 days'),
    (b_group, 'Other', 'Resort may not have 3 twin rooms on the first night.',
     s_ops, now() - interval '2 days', 'Being Handled', null, null);

  -- -------------------------------------------------------------------
  -- 11. Scraped listings (demo rows for Component 4; one exact duplicate)
  --     Component 4 will add real rows from its scraper.
  -- -------------------------------------------------------------------
  insert into scraped_listings (source_name, source_url, destination_name, country_location, package_name,
                                description, advertised_price, price_currency, duration_text,
                                included_activities, accommodation_info, experience_category, date_collected) values
    ('Sample travel site', 'https://travel-site.example/zanzibar-beach-week', 'Zanzibar', 'Tanzania',
     'Zanzibar Beach Week', 'Seven nights on the north coast with a Stone Town tour.', 1600000, 'NGN', '7 nights',
     'Stone Town tour, snorkelling', 'Beach resort', 'Beach', now() - interval '3 days'),
    ('Sample travel site', 'https://travel-site.example/cape-town-explorer', 'Cape Town', 'South Africa',
     'Cape Town Explorer', 'City, mountain and coast in six days.', 2200000, 'NGN', '6 days',
     'Table Mountain, Cape Point', 'City hotel', 'City break', now() - interval '3 days'),
    ('Sample tours blog', 'https://tours-blog.example/marrakech-food-tour', 'Marrakech', 'Morocco',
     'Marrakech Food and Markets', 'Four days of markets, cooking and riads.', 1100000, 'NGN', '4 days',
     'Cooking class, medina tour', 'Riad', 'Culture and food', now() - interval '2 days'),
    ('Sample tours blog', 'https://tours-blog.example/mara-safari-3-days', 'Maasai Mara', 'Kenya',
     'Mara Safari Short Break', 'Three days of game drives from Nairobi.', 1500000, 'NGN', '3 days',
     'Game drives', 'Tented camp', 'Wildlife', now() - interval '2 days'),
    -- same listing collected again the next day -> flagged as duplicate automatically
    ('Sample travel site', 'https://travel-site.example/zanzibar-beach-week', 'Zanzibar', 'Tanzania',
     'Zanzibar Beach Week', 'Seven nights on the north coast with a Stone Town tour.', 1600000, 'NGN', '7 nights',
     'Stone Town tour, snorkelling', 'Beach resort', 'Beach', now() - interval '2 days');

  -- -------------------------------------------------------------------
  -- 12. Communication history (messages already "sent" in the past)
  --     Event names match Component 11 (New enquiry, Reservation requested,
  --     Supplier confirmed) and the feedback view (Feedback request).
  -- -------------------------------------------------------------------
  insert into communication_log (customer_id, enquiry_id, booking_id, quotation_id, reservation_id,
                                 channel, event_type, recipient, subject, message_summary, sent_at)
  values
    (c_chiamaka, e_chiamaka, null, null, null, 'Email', 'New enquiry', 'chiamaka.obi@example.com',
     'We received your TravelMate enquiry', 'Acknowledgement for Cape Town enquiry', now() - interval '30 days'),
    (c_chiamaka, e_chiamaka, null, q_chiamaka, null, 'Email', 'Quotation sent', 'chiamaka.obi@example.com',
     'Your Cape Town quotation', 'Quotation sent, valid for 6 weeks', now() - interval '28 days'),
    (c_chiamaka, null, b_chiamaka, null, null, 'Email', 'Booking confirmation', 'chiamaka.obi@example.com',
     'Your Cape Town booking is confirmed', 'Booking confirmation with reference', now() - interval '27 days'),
    (c_chiamaka, null, b_chiamaka_past, null, null, 'Email', 'Feedback request', 'chiamaka.obi@example.com',
     'How was your trip?', 'Feedback request after completed trip', now() - interval '95 days'),
    (c_halima, e_halima, null, q_halima, null, 'Email', 'Quotation sent', 'halima.sani@example.com',
     'Your Dubai quotation', 'Quotation sent', now() - interval '13 days'),
    (c_ibrahim, null, b_group, null, r_group_hotel, 'Telegram', 'Reservation requested', 'TravelMate staff channel',
     null, 'Palm Reef Hotel rooms requested for group booking', now() - interval '3 days'),
    (c_ngozi, e_ngozi, null, null, null, 'Email', 'New enquiry', 'ngozi.eze@example.com',
     'We received your TravelMate enquiry', 'Acknowledgement sent; staff have not replied yet', now() - interval '2 days');

  raise notice 'Sample transactions loaded: 11 customers, 11 enquiries, 8 quotations, 8 bookings.';
end;
$$;

commit;

-- =====================================================================
-- End of seed.sql
-- =====================================================================
