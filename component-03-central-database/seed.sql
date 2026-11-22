-- =====================================================================
-- TravelMate (Group 06) - seed.sql
-- Run AFTER schema.sql, once. SAMPLE DATA ONLY: fictional staff and suppliers,
-- simulated prices, example.com emails, no real people.
-- Customers, enquiries, quotations, bookings and payments are NOT seeded on purpose:
-- create them through the website and admin screens so the demo shows real flows.
-- =====================================================================

-- Staff (fictional)
insert into staff (full_name, email, role) values
  ('Amina Bello',  'amina.bello@travelmate.example',  'Admin'),
  ('Tunde Okafor', 'tunde.okafor@travelmate.example', 'Operations'),
  ('Grace Eze',    'grace.eze@travelmate.example',    'Support')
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
