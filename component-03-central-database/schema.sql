-- =====================================================================
-- TravelMate (Group 06) - schema.sql
-- Component 3: Central Database and Record Management (owner: Aminat Ajagbe)
-- Based on the starter draft by Suleman Joseph (Component 11).
--
-- Target: Supabase (PostgreSQL 15+). Run ONCE on an EMPTY project:
--   Supabase > SQL Editor > New query > paste this whole file > Run.
--   If Supabase warns that tables are created without Row Level Security,
--   choose "Run without RLS": section 17 enables RLS on every table itself.
-- Then run seed.sql for the sample data.
-- The whole file runs as one transaction: if any part fails, nothing is created.
--
-- Rules from the capstone brief:
--   * Sample information and simulated transactions only (no real customers).
--   * Payments are RECORDS only. Nothing here processes real money.
--   * Status words are exactly the ones in the brief.
-- Default currency is NGN. Change the default in packages if the group decides otherwise.
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- 0. Reference number sequences (CUS-00001, ENQ-00001, BKG-00001 ...)
-- ---------------------------------------------------------------------
create sequence if not exists customer_ref_seq    start 1;
create sequence if not exists package_ref_seq     start 1;
create sequence if not exists group_ref_seq       start 1;
create sequence if not exists enquiry_ref_seq     start 1;
create sequence if not exists quotation_ref_seq   start 1;
create sequence if not exists booking_ref_seq     start 1;
create sequence if not exists payment_ref_seq     start 1;
create sequence if not exists supplier_ref_seq    start 1;
create sequence if not exists reservation_ref_seq start 1;
create sequence if not exists itinerary_ref_seq   start 1;
create sequence if not exists ticket_ref_seq      start 1;


-- ---------------------------------------------------------------------
-- 1. Staff
-- ---------------------------------------------------------------------
create table if not exists staff (
  id          bigint generated always as identity primary key,
  full_name   text not null,
  email       text not null unique,
  role        text not null default 'Agent'
              check (role in ('Admin','Agent','Operations','Support','Finance')),
  is_active   boolean not null default true,
  auth_user_id uuid unique,          -- optional link to the staff member's Supabase login (auth.users.id)
  created_at  timestamptz not null default now()
);


-- ---------------------------------------------------------------------
-- 2. Customers (Component 2A). Previous bookings and communication
--    history come from the bookings and communication_log tables.
-- ---------------------------------------------------------------------
create table if not exists customers (
  id                  bigint generated always as identity primary key,
  customer_ref        text not null unique
                      default ('CUS-' || lpad(nextval('customer_ref_seq')::text, 5, '0')),
  full_name           text not null,
  email               text not null,
  phone               text,
  travel_preferences  text,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);
create unique index if not exists customers_email_lower_key on customers (lower(email));


-- ---------------------------------------------------------------------
-- 3. Destinations and packages (Components 1B, 1C, 2B)
-- ---------------------------------------------------------------------
create table if not exists destinations (
  id                    bigint generated always as identity primary key,
  name                  text not null unique,
  country               text not null,
  location              text,
  description           text,
  popular_attractions   text,
  available_experiences text,
  travel_information    text,
  image_url             text,
  is_featured           boolean not null default false,
  created_at            timestamptz not null default now()
);

create table if not exists packages (
  id                    bigint generated always as identity primary key,
  package_ref           text not null unique
                        default ('PKG-' || lpad(nextval('package_ref_seq')::text, 4, '0')),
  name                  text not null,
  destination_id        bigint not null references destinations(id)
                        on update cascade on delete restrict,
  description           text,
  duration_days         integer not null check (duration_days > 0),
  price                 numeric(12,2) not null check (price >= 0),
  currency              text not null default 'NGN',
  accommodation_details text,
  included_activities   text,
  exclusions            text,
  booking_conditions    text,
  image_url             text,
  is_popular            boolean not null default false,
  status                text not null default 'Draft'
                        check (status in ('Draft','Open','Closed')),
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

-- One package can run on several dates. Each date (departure) has its own capacity.
-- spaces_booked and status (Open / Full) are maintained automatically by triggers below.
create table if not exists package_departures (
  id               bigint generated always as identity primary key,
  package_id       bigint not null references packages(id)
                   on update cascade on delete cascade,
  start_date       date not null,
  end_date         date not null,
  capacity         integer not null check (capacity > 0),
  spaces_booked    integer not null default 0 check (spaces_booked >= 0),
  spaces_available integer generated always as (capacity - spaces_booked) stored,
  status           text not null default 'Open'
                   check (status in ('Open','Full','Closed')),
  created_at       timestamptz not null default now(),
  check (end_date >= start_date),
  check (spaces_booked <= capacity)
);


-- ---------------------------------------------------------------------
-- 4. Group travel (Component 2C). Remaining capacity comes from the departure.
-- ---------------------------------------------------------------------
create table if not exists group_trips (
  id                   bigint generated always as identity primary key,
  group_ref            text not null unique
                       default ('GRP-' || lpad(nextval('group_ref_seq')::text, 4, '0')),
  group_name           text,
  package_id           bigint not null references packages(id)
                       on update cascade on delete restrict,
  departure_id         bigint not null references package_departures(id)
                       on update cascade on delete restrict,
  group_leader_id      bigint not null references customers(id)
                       on update cascade on delete restrict,
  number_of_travellers integer not null check (number_of_travellers > 0),
  status               text not null default 'Forming'
                       check (status in ('Forming','Confirmed','Cancelled','Completed')),
  -- Group leader's own completion status (issue #4). If the leader is also a
  -- participant row, keep both in step.
  leader_registration_complete boolean not null default false,
  leader_documents_complete    boolean not null default false,
  created_at           timestamptz not null default now()
);

-- A participant can be linked to an existing customer (customer_id) or added
-- by name only. The same customer cannot appear twice in one group.
create table if not exists group_participants (
  id                    bigint generated always as identity primary key,
  group_trip_id         bigint not null references group_trips(id)
                        on update cascade on delete cascade,
  customer_id           bigint references customers(id)
                        on update cascade on delete set null,
  full_name             text not null,
  email                 text,
  phone                 text,
  registration_complete boolean not null default false,
  documents_complete    boolean not null default false,
  created_at            timestamptz not null default now(),
  constraint group_participants_trip_customer_key unique (group_trip_id, customer_id)
);


-- ---------------------------------------------------------------------
-- 5. Enquiries (Component 5)
-- ---------------------------------------------------------------------
create table if not exists enquiries (
  id                     bigint generated always as identity primary key,
  enquiry_ref            text not null unique
                         default ('ENQ-' || lpad(nextval('enquiry_ref_seq')::text, 5, '0')),
  customer_id            bigint not null references customers(id)
                         on update cascade on delete restrict,
  category               text not null default 'General Travel Enquiry'
                         check (category in ('Holiday Package','Group Trip','Customised Travel',
                                             'Accommodation','Transport','Guided Tour',
                                             'General Travel Enquiry')),
  destination_id         bigint references destinations(id)
                         on update cascade on delete set null,
  preferred_destination  text,
  package_id             bigint references packages(id)
                         on update cascade on delete set null,
  preferred_start_date   date,
  preferred_end_date     date,
  number_of_travellers   integer check (number_of_travellers is null or number_of_travellers > 0),
  budget                 numeric(12,2) check (budget is null or budget >= 0),
  accommodation_preferences text,
  additional_requirements   text,
  status                 text not null default 'New'
                         check (status in ('New','Under Review','Additional Information Required',
                                           'Quotation Preparation','Quotation Sent',
                                           'Converted to Booking','Closed')),
  assigned_staff_id      bigint references staff(id)
                         on update cascade on delete set null,
  enquiry_date           timestamptz not null default now(),
  last_staff_response_at timestamptz,
  updated_at             timestamptz not null default now(),
  check (preferred_end_date is null or preferred_start_date is null
         or preferred_end_date >= preferred_start_date)
);

create table if not exists enquiry_notes (
  id          bigint generated always as identity primary key,
  enquiry_id  bigint not null references enquiries(id)
              on update cascade on delete cascade,
  staff_id    bigint references staff(id) on update cascade on delete set null,
  note        text not null,
  created_at  timestamptz not null default now()
);


-- ---------------------------------------------------------------------
-- 6. Quotations (Component 6A, 6B). The total is calculated by the database.
-- ---------------------------------------------------------------------
create table if not exists quotations (
  id                   bigint generated always as identity primary key,
  quotation_ref        text not null unique
                       default ('QUO-' || lpad(nextval('quotation_ref_seq')::text, 5, '0')),
  enquiry_id           bigint references enquiries(id)
                       on update cascade on delete set null,
  customer_id          bigint not null references customers(id)
                       on update cascade on delete restrict,
  destination_id       bigint references destinations(id)
                       on update cascade on delete set null,
  package_id           bigint references packages(id)
                       on update cascade on delete set null,
  departure_id         bigint references package_departures(id)
                       on update cascade on delete set null,
  travel_start_date    date,
  travel_end_date      date,
  number_of_travellers integer not null check (number_of_travellers > 0),
  selected_services    text,
  accommodation_cost   numeric(12,2) not null default 0 check (accommodation_cost >= 0),
  transport_cost       numeric(12,2) not null default 0 check (transport_cost >= 0),
  activity_cost        numeric(12,2) not null default 0 check (activity_cost >= 0),
  other_charges        numeric(12,2) not null default 0 check (other_charges >= 0),
  total_estimated_cost numeric(12,2) generated always as
                       (accommodation_cost + transport_cost + activity_cost + other_charges) stored,
  valid_until          date,
  status               text not null default 'Draft'
                       check (status in ('Draft','Sent','Awaiting Response',
                                         'Accepted','Rejected','Expired')),
  sent_at              timestamptz,
  created_by           bigint references staff(id) on update cascade on delete set null,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);


-- ---------------------------------------------------------------------
-- 7. Bookings (Component 6C, 6D)
--    With a package departure: package, travel dates and capacity are handled
--    automatically. Without one (Customised Travel, Accommodation, Transport):
--    package and departure stay empty and a travel start date is required.
-- ---------------------------------------------------------------------
create table if not exists bookings (
  id                      bigint generated always as identity primary key,
  booking_ref             text not null unique
                          default ('BKG-' || lpad(nextval('booking_ref_seq')::text, 5, '0')),
  customer_id             bigint not null references customers(id)
                          on update cascade on delete restrict,
  quotation_id            bigint unique references quotations(id)
                          on update cascade on delete set null,
  package_id              bigint references packages(id)
                          on update cascade on delete restrict,
  departure_id            bigint references package_departures(id)
                          on update cascade on delete restrict,
  group_trip_id           bigint references group_trips(id)
                          on update cascade on delete set null,
  travel_start_date       date,
  travel_end_date         date,
  number_of_travellers    integer not null check (number_of_travellers > 0),
  total_amount            numeric(12,2) not null check (total_amount >= 0),
  status                  text not null default 'Pending'
                          check (status in ('Pending','Confirmed','Awaiting Information',
                                            'Cancelled','Completed')),
  outstanding_information text,
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now()
);


-- ---------------------------------------------------------------------
-- 8. Payment RECORDS (Component 7). No real payments are processed.
--    One payment record per booking (created automatically with the booking).
--    Each recorded payment or refund goes into payment_entries.
--    amount_recorded, outstanding_balance and status are calculated by rules,
--    never by AI.
-- ---------------------------------------------------------------------
create table if not exists payments (
  id                     bigint generated always as identity primary key,
  payment_ref            text not null unique
                         default ('PAY-' || lpad(nextval('payment_ref_seq')::text, 5, '0')),
  booking_id             bigint not null unique references bookings(id)
                         on update cascade on delete cascade,
  customer_id            bigint not null references customers(id)
                         on update cascade on delete restrict,
  expected_amount        numeric(12,2) not null check (expected_amount >= 0),
  amount_recorded        numeric(12,2) not null default 0,
  outstanding_balance    numeric(12,2) generated always as (expected_amount - amount_recorded) stored,
  last_payment_date      date,
  last_payment_reference text,
  status                 text not null default 'Not Paid'
                         check (status in ('Not Paid','Partially Paid','Fully Paid',
                                           'Awaiting Verification','Refunded')),
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now()
);

create table if not exists payment_entries (
  id                 bigint generated always as identity primary key,
  payment_id         bigint not null references payments(id)
                     on update cascade on delete cascade,
  entry_type         text not null default 'Payment' check (entry_type in ('Payment','Refund')),
  amount             numeric(12,2) not null check (amount > 0),
  payment_date       date not null default current_date,
  payment_reference  text,
  method             text,
  verified           boolean not null default false,
  verified_by        bigint references staff(id) on update cascade on delete set null,
  verified_at        timestamptz,
  rejected           boolean not null default false,   -- staff rejected this entry after review
  rejected_at        timestamptz,
  rejected_by        bigint,
  notes              text,
  created_at         timestamptz not null default now(),
  constraint payment_entries_verification_check check (not (verified = true and rejected = true))
);


-- ---------------------------------------------------------------------
-- 9. Suppliers and reservations (Component 8)
-- ---------------------------------------------------------------------
create table if not exists suppliers (
  id               bigint generated always as identity primary key,
  supplier_ref     text not null unique
                   default ('SUP-' || lpad(nextval('supplier_ref_seq')::text, 4, '0')),
  name             text not null,
  contact_person   text,
  email            text,
  phone            text,
  category         text not null
                   check (category in ('Accommodation','Transport','Tour Guide','Activities',
                                       'Event or Attraction Provider','Other Travel Services')),
  location         text,
  services_offered text,
  notes            text,
  is_active        boolean not null default true,
  created_at       timestamptz not null default now()
);

create table if not exists reservations (
  id                    bigint generated always as identity primary key,
  reservation_ref       text not null unique
                        default ('RSV-' || lpad(nextval('reservation_ref_seq')::text, 5, '0')),
  booking_id            bigint not null references bookings(id)
                        on update cascade on delete cascade,
  supplier_id           bigint not null references suppliers(id)
                        on update cascade on delete restrict,
  service_required      text not null,
  reservation_date      date,
  confirmation_reference text,
  status                text not null default 'Not Requested'
                        check (status in ('Not Requested','Requested','Awaiting Confirmation',
                                          'Confirmed','Rejected','Cancelled')),
  responsible_staff_id  bigint references staff(id) on update cascade on delete set null,
  requested_at          timestamptz,
  confirmed_at          timestamptz,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);


-- ---------------------------------------------------------------------
-- 10. Itineraries and travel preparation (Component 9)
-- ---------------------------------------------------------------------
create table if not exists itineraries (
  id                     bigint generated always as identity primary key,
  itinerary_ref          text not null unique
                         default ('ITN-' || lpad(nextval('itinerary_ref_seq')::text, 5, '0')),
  booking_id             bigint not null unique references bookings(id)
                         on update cascade on delete cascade,
  group_trip_id          bigint references group_trips(id)
                         on update cascade on delete set null,
  destination_id         bigint references destinations(id)
                         on update cascade on delete set null,
  travel_start_date      date,
  travel_end_date        date,
  accommodation          text,
  transport_information  text,
  tour_guide_supplier_id bigint references suppliers(id)
                         on update cascade on delete set null,
  tour_guide_details     text,
  important_instructions text,
  version                integer not null default 1,
  last_shared_at         timestamptz,
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now()
);

create table if not exists itinerary_days (
  id            bigint generated always as identity primary key,
  itinerary_id  bigint not null references itineraries(id)
                on update cascade on delete cascade,
  day_number    integer not null check (day_number > 0),
  day_date      date,
  title         text,
  activities    text,
  accommodation text,
  transport_notes text,
  unique (itinerary_id, day_number)
);

create table if not exists preparation_items (
  id           bigint generated always as identity primary key,
  booking_id   bigint not null references bookings(id)
               on update cascade on delete cascade,
  item_type    text not null
               check (item_type in ('Missing Registration Information','Outstanding Documents',
                                    'Unconfirmed Reservation','Incomplete Travel Instructions','Other')),
  description  text,
  is_resolved  boolean not null default false,
  created_at   timestamptz not null default now(),
  resolved_at  timestamptz
);


-- ---------------------------------------------------------------------
-- 11. Customer support and trip issues (Component 10)
-- ---------------------------------------------------------------------
create table if not exists support_tickets (
  id                bigint generated always as identity primary key,
  ticket_ref        text not null unique
                    default ('TKT-' || lpad(nextval('ticket_ref_seq')::text, 5, '0')),
  customer_id       bigint not null references customers(id)
                    on update cascade on delete restrict,
  booking_id        bigint references bookings(id)
                    on update cascade on delete set null,
  category          text not null default 'General Enquiry'
                    check (category in ('Booking Enquiry','Travel Date Change','Accommodation Issue',
                                        'Transport Issue','Itinerary Question','Cancellation Request',
                                        'Travel Documentation','Complaint','General Enquiry')),
  description       text not null,
  priority          text not null default 'Medium'
                    check (priority in ('Low','Medium','High','Urgent')),
  assigned_staff_id bigint references staff(id) on update cascade on delete set null,
  date_received     timestamptz not null default now(),
  response          text,
  ai_summary        text,
  resolution_status text not null default 'Open'
                    check (resolution_status in ('Open','In Progress','Resolved','Closed')),
  resolved_at       timestamptz,
  updated_at        timestamptz not null default now()
);

create table if not exists trip_issues (
  id               bigint generated always as identity primary key,
  booking_id       bigint not null references bookings(id)
                   on update cascade on delete cascade,
  issue_type       text not null
                   check (issue_type in ('Cancelled Activity','Accommodation Change',
                                         'Transport Delay','Customer Complaint','Other')),
  description      text not null,
  reported_by      bigint references staff(id) on update cascade on delete set null,
  reported_at      timestamptz not null default now(),
  status           text not null default 'Open'
                   check (status in ('Open','Being Handled','Resolved')),
  resolution_notes text,
  resolved_at      timestamptz
);


-- ---------------------------------------------------------------------
-- 12. Market research / web scraping results (Component 4)
--     content_hash and the duplicate flag are set automatically by a trigger.
-- ---------------------------------------------------------------------
create table if not exists scraped_listings (
  id                  bigint generated always as identity primary key,
  source_name         text,
  source_url          text not null,
  destination_name    text,
  country_location    text,
  package_name        text,
  description         text,
  advertised_price    numeric(12,2),
  price_currency      text,
  duration_text       text,
  included_activities text,
  accommodation_info  text,
  experience_category text,
  ai_summary          text,
  date_collected      timestamptz not null default now(),
  content_hash        text,
  is_duplicate        boolean not null default false,
  duplicate_of        bigint references scraped_listings(id) on delete set null
);


-- ---------------------------------------------------------------------
-- 13. Communication history (Component 2A, Component 11)
-- ---------------------------------------------------------------------
create table if not exists communication_log (
  id               bigint generated always as identity primary key,
  customer_id      bigint references customers(id)  on update cascade on delete set null,
  enquiry_id       bigint references enquiries(id)  on update cascade on delete set null,
  booking_id       bigint references bookings(id)   on update cascade on delete set null,
  quotation_id     bigint references quotations(id) on update cascade on delete set null,
  payment_id       bigint references payments(id)   on update cascade on delete set null,
  reservation_id   bigint references reservations(id) on update cascade on delete set null,
  support_ticket_id bigint references support_tickets(id) on update cascade on delete set null,
  channel          text not null default 'Email'
                   check (channel in ('Email','Telegram','Slack','SMS','Internal')),
  event_type       text not null,
  recipient        text,
  subject          text,
  message_summary  text,
  delivery_status  text not null default 'Sent'
                   check (delivery_status in ('Sent','Failed','Skipped')),
  sent_at          timestamptz not null default now()
);


-- ---------------------------------------------------------------------
-- 14. Indexes
-- ---------------------------------------------------------------------
create index if not exists idx_enquiries_customer     on enquiries (customer_id);
create index if not exists idx_enquiries_status       on enquiries (status);
create index if not exists idx_quotations_customer    on quotations (customer_id);
create index if not exists idx_quotations_status      on quotations (status, valid_until);
create index if not exists idx_bookings_customer      on bookings (customer_id);
create index if not exists idx_bookings_departure     on bookings (departure_id);
create index if not exists idx_bookings_status        on bookings (status);
create index if not exists idx_departures_package     on package_departures (package_id);
create index if not exists idx_group_participants_customer on group_participants (customer_id);
create index if not exists idx_reservations_booking   on reservations (booking_id);
create index if not exists idx_reservations_status    on reservations (status);
create index if not exists idx_payment_entries_pay    on payment_entries (payment_id);
create index if not exists idx_support_customer       on support_tickets (customer_id);
create index if not exists idx_comm_log_customer      on communication_log (customer_id);
create index if not exists idx_comm_log_booking       on communication_log (booking_id, event_type);
create index if not exists idx_comm_log_enquiry       on communication_log (enquiry_id, event_type);
create index if not exists idx_comm_log_quotation     on communication_log (quotation_id, event_type);
create index if not exists idx_comm_log_payment       on communication_log (payment_id, event_type);
create index if not exists idx_comm_log_reservation   on communication_log (reservation_id, event_type);
create index if not exists idx_comm_log_ticket        on communication_log (support_ticket_id, event_type);
create index if not exists idx_scraped_hash           on scraped_listings (content_hash);


-- ---------------------------------------------------------------------
-- 15. Functions and triggers (business rules live in the database)
-- ---------------------------------------------------------------------

-- 15a. Keep updated_at current
create or replace function set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

do $$
declare
  t text;
begin
  foreach t in array array['customers','packages','enquiries','quotations','bookings',
                           'payments','reservations','itineraries','support_tickets']
  loop
    execute format(
      'create or replace trigger trg_%s_updated_at before update on %I
         for each row execute function set_updated_at()', t, t);
  end loop;
end;
$$;

-- 15b. Package capacity: recalculate booked spaces and Open / Full status of a departure
create or replace function refresh_departure_capacity(p_departure_id bigint)
returns void
language plpgsql
as $$
declare
  v_booked integer;
begin
  if p_departure_id is null then
    return;
  end if;

  select coalesce(sum(number_of_travellers), 0)
    into v_booked
    from bookings
   where departure_id = p_departure_id
     and status <> 'Cancelled';

  update package_departures
     set spaces_booked = v_booked,
         status = case
                    when status = 'Closed'      then 'Closed'
                    when v_booked >= capacity   then 'Full'
                    else 'Open'
                  end
   where id = p_departure_id;
end;
$$;

-- Before a booking is saved:
--   * with a departure: fill in the package and travel dates, refuse overbooking,
--     and refuse a departure that belongs to a different package
--   * without a departure: travel start date is required (no capacity check)
create or replace function bookings_capacity_guard()
returns trigger
language plpgsql
as $$
declare
  dep            record;
  v_other_booked integer;
begin
  if new.departure_id is null then
    if new.travel_start_date is null then
      raise exception 'A booking without a package departure needs a travel start date';
    end if;
    return new;
  end if;

  select * into dep
    from package_departures
   where id = new.departure_id
   for update;

  if not found then
    raise exception 'Departure % does not exist', new.departure_id;
  end if;

  if new.package_id is null then
    new.package_id := dep.package_id;
  elsif new.package_id <> dep.package_id then
    raise exception 'Departure % does not belong to package %', new.departure_id, new.package_id;
  end if;

  if new.travel_start_date is null then
    new.travel_start_date := dep.start_date;
  end if;
  if new.travel_end_date is null then
    new.travel_end_date := dep.end_date;
  end if;

  if new.status <> 'Cancelled' then
    select coalesce(sum(number_of_travellers), 0)
      into v_other_booked
      from bookings
     where departure_id = new.departure_id
       and status <> 'Cancelled'
       and id is distinct from new.id;

    if v_other_booked + new.number_of_travellers > dep.capacity then
      raise exception 'Not enough spaces: % available, % requested',
        dep.capacity - v_other_booked, new.number_of_travellers;
    end if;
  end if;

  return new;
end;
$$;

-- After a booking changes: update the departure's booked spaces and status
create or replace function bookings_refresh_capacity()
returns trigger
language plpgsql
as $$
declare
  v_new_dep bigint;
  v_old_dep bigint;
begin
  if tg_op in ('INSERT', 'UPDATE') then
    v_new_dep := new.departure_id;
  end if;
  if tg_op in ('UPDATE', 'DELETE') then
    v_old_dep := old.departure_id;
  end if;

  perform refresh_departure_capacity(v_new_dep);
  if v_old_dep is not null and v_old_dep is distinct from v_new_dep then
    perform refresh_departure_capacity(v_old_dep);
  end if;

  return null;
end;
$$;

-- After a booking is created or its amount changes: keep its payment record in step
create or replace function bookings_sync_payment()
returns trigger
language plpgsql
as $$
declare
  v_payment_id bigint;
begin
  if tg_op = 'INSERT' then
    insert into payments (booking_id, customer_id, expected_amount)
    values (new.id, new.customer_id, new.total_amount)
    on conflict (booking_id) do nothing;
  else
    if new.total_amount is distinct from old.total_amount then
      update payments
         set expected_amount = new.total_amount
       where booking_id = new.id
      returning id into v_payment_id;
      perform recompute_payment(v_payment_id);
    end if;
  end if;
  return null;
end;
$$;

-- 15c. Payment status by rules (never by AI):
--      Only VERIFIED entries that were not rejected count towards the amount recorded.
--      any entry still waiting for verification -> Awaiting Verification
--      refunded in full                         -> Refunded
--      recorded >= expected                     -> Fully Paid
--      recorded > 0                             -> Partially Paid
--      otherwise                                -> Not Paid
create or replace function recompute_payment(p_payment_id bigint)
returns void
language plpgsql
as $$
declare
  v_expected   numeric(12,2);
  v_paid       numeric(12,2);
  v_refunded   numeric(12,2);
  v_unverified integer;
  v_net        numeric(12,2);
  v_last_date  date;
  v_last_ref   text;
  v_status     text;
begin
  if p_payment_id is null then
    return;
  end if;

  select expected_amount into v_expected from payments where id = p_payment_id;
  if not found then
    return;
  end if;

  select coalesce(sum(amount) filter (where entry_type = 'Payment' and verified = true and rejected = false), 0),
         coalesce(sum(amount) filter (where entry_type = 'Refund'  and verified = true and rejected = false), 0),
         count(*) filter (where verified = false and rejected = false)
    into v_paid, v_refunded, v_unverified
    from payment_entries
   where payment_id = p_payment_id;

  v_net := v_paid - v_refunded;

  select payment_date, payment_reference
    into v_last_date, v_last_ref
    from payment_entries
   where payment_id = p_payment_id
     and entry_type = 'Payment'
     and verified = true
     and rejected = false
   order by payment_date desc, id desc
   limit 1;

  if v_unverified > 0 then
    v_status := 'Awaiting Verification';
  elsif v_refunded > 0 and v_net <= 0 then
    v_status := 'Refunded';
  elsif v_expected > 0 and v_net >= v_expected then
    v_status := 'Fully Paid';
  elsif v_net > 0 then
    v_status := 'Partially Paid';
  else
    v_status := 'Not Paid';
  end if;

  update payments
     set amount_recorded        = v_net,
         last_payment_date      = v_last_date,
         last_payment_reference = v_last_ref,
         status                 = v_status
   where id = p_payment_id;
end;
$$;

-- Payment staff check (used by the payment workflows, Component 7):
-- true when the signed-in user is linked to an active Admin or Operations staff record
create or replace function is_authorized_payment_staff()
returns boolean
language sql
stable
security definer
set search_path to ''
as $$
  select exists (
    select 1
      from public.staff s
     where s.auth_user_id = (select auth.uid())
       and s.is_active = true
       and lower(s.role) in ('admin', 'operations')
  );
$$;

create or replace function payment_entries_recompute()
returns trigger
language plpgsql
as $$
begin
  if tg_op = 'DELETE' then
    perform recompute_payment(old.payment_id);
  else
    perform recompute_payment(new.payment_id);
    if tg_op = 'UPDATE' then
      if old.payment_id is distinct from new.payment_id then
        perform recompute_payment(old.payment_id);
      end if;
    end if;
  end if;
  return null;
end;
$$;

-- 15d. Scraped listings: build a content hash and flag duplicates
create or replace function scraped_listings_flag_duplicate()
returns trigger
language plpgsql
as $$
declare
  v_first_id bigint;
begin
  if new.content_hash is null then
    new.content_hash := md5(
      lower(coalesce(new.source_url, '')) || '|' ||
      lower(coalesce(new.package_name, '')) || '|' ||
      lower(coalesce(new.destination_name, '')) || '|' ||
      coalesce(new.advertised_price::text, '')
    );
  end if;

  select min(id) into v_first_id
    from scraped_listings
   where content_hash = new.content_hash;

  if v_first_id is not null then
    new.is_duplicate := true;
    new.duplicate_of := v_first_id;
  end if;

  return new;
end;
$$;

-- 15e. Convert an Accepted quotation into a booking (Component 6C)
--   Usage (SQL):           select * from convert_quotation_to_booking(1);
--   Usage (n8n / Lovable): Supabase RPC "convert_quotation_to_booking"
--                          with {"p_quotation_id": 1}
--   * Only quotations with status Accepted can be converted.
--   * Calling it twice for the same quotation returns the existing booking
--     instead of creating a second one (safe for n8n retries).
--   * The booking copies customer, package, departure, dates, travellers and
--     the quotation total. Its payment record is created automatically.
--   * Capacity is checked by the booking rules above.
--   * The linked enquiry is set to Converted to Booking.
create or replace function convert_quotation_to_booking(p_quotation_id bigint)
returns bookings
language plpgsql
as $$
declare
  q       quotations%rowtype;
  v_book  bookings%rowtype;
begin
  select * into q from quotations where id = p_quotation_id for update;
  if not found then
    raise exception 'Quotation % does not exist', p_quotation_id;
  end if;

  select * into v_book from bookings where quotation_id = q.id;
  if found then
    return v_book;
  end if;

  if q.status <> 'Accepted' then
    raise exception 'Quotation % has status %, only Accepted quotations can become bookings',
      q.quotation_ref, q.status;
  end if;

  insert into bookings (customer_id, quotation_id, package_id, departure_id,
                        travel_start_date, travel_end_date, number_of_travellers,
                        total_amount, status)
  values (q.customer_id, q.id, q.package_id, q.departure_id,
          q.travel_start_date, q.travel_end_date, q.number_of_travellers,
          q.total_estimated_cost, 'Pending')
  returning * into v_book;

  if q.enquiry_id is not null then
    update enquiries
       set status = 'Converted to Booking'
     where id = q.enquiry_id;
  end if;

  return v_book;
end;
$$;

-- 15f. Expire quotations past their validity date (Component 6B)
--   Run daily from an n8n Schedule Trigger: Supabase RPC "expire_quotations".
--   Returns the number of quotations changed to Expired.
create or replace function expire_quotations()
returns integer
language plpgsql
as $$
declare
  v_count integer;
begin
  update quotations
     set status = 'Expired'
   where status in ('Sent','Awaiting Response')
     and valid_until is not null
     and valid_until < current_date;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- 15g. Attach the triggers
create or replace trigger trg_bookings_capacity_guard
  before insert or update on bookings
  for each row execute function bookings_capacity_guard();

create or replace trigger trg_bookings_refresh_capacity
  after insert or update or delete on bookings
  for each row execute function bookings_refresh_capacity();

create or replace trigger trg_bookings_sync_payment
  after insert or update on bookings
  for each row execute function bookings_sync_payment();

create or replace trigger trg_payment_entries_recompute
  after insert or update or delete on payment_entries
  for each row execute function payment_entries_recompute();

create or replace trigger trg_scraped_listings_duplicate
  before insert on scraped_listings
  for each row execute function scraped_listings_flag_duplicate();


-- ---------------------------------------------------------------------
-- 16. Views for follow-ups, reminders and dashboards (Components 5E, 7D,
--     8E, 9C, 11, 12). n8n schedules read the follow-up views.
-- ---------------------------------------------------------------------

-- Public catalogue with live availability (Component 1C)
create or replace view package_availability with (security_invoker = true) as
select pd.id            as departure_id,
       p.id             as package_id,
       p.package_ref,
       p.name           as package_name,
       d.name           as destination_name,
       d.country,
       p.duration_days,
       p.price,
       p.currency,
       pd.start_date,
       pd.end_date,
       pd.capacity,
       pd.spaces_booked,
       pd.spaces_available,
       pd.status        as departure_status,
       p.status         as package_status
  from package_departures pd
  join packages p     on p.id = pd.package_id
  join destinations d on d.id = p.destination_id;

-- Enquiries with no response within 24 hours, or stuck in Quotation Preparation over 48 hours
create or replace view v_enquiries_needing_followup with (security_invoker = true) as
select e.id,
       e.enquiry_ref,
       e.status,
       e.category,
       e.enquiry_date,
       c.full_name,
       c.email,
       e.assigned_staff_id,
       case when e.last_staff_response_at is null then 'No response yet'
            else 'Quotation overdue' end as followup_reason
  from enquiries e
  join customers c on c.id = e.customer_id
 where e.status in ('New','Under Review','Additional Information Required','Quotation Preparation')
   and (
         (e.last_staff_response_at is null and e.enquiry_date < now() - interval '24 hours')
      or (e.status = 'Quotation Preparation' and e.updated_at < now() - interval '48 hours')
       );

-- Quotations that are about to expire (3 days) or have already passed their validity date
create or replace view v_quotations_expiring with (security_invoker = true) as
select q.id,
       q.quotation_ref,
       q.status,
       q.valid_until,
       (q.valid_until - current_date) as days_left,
       q.total_estimated_cost,
       c.full_name,
       c.email
  from quotations q
  join customers c on c.id = q.customer_id
 where q.status in ('Sent','Awaiting Response')
   and q.valid_until is not null
   and q.valid_until <= current_date + 3;

-- Reservations waiting for a supplier answer (notify the responsible staff member)
create or replace view v_reservations_awaiting_confirmation with (security_invoker = true) as
select r.id,
       r.reservation_ref,
       r.status,
       r.service_required,
       r.requested_at,
       b.booking_ref,
       s.name  as supplier_name,
       s.email as supplier_email,
       st.full_name as responsible_staff,
       st.email     as responsible_staff_email
  from reservations r
  join bookings b  on b.id = r.booking_id
  join suppliers s on s.id = r.supplier_id
  left join staff st on st.id = r.responsible_staff_id
 where r.status in ('Requested','Awaiting Confirmation');

-- Booking and payment summary (Component 7, payment record summary report)
create or replace view v_booking_payment_summary with (security_invoker = true) as
select b.booking_ref,
       b.status          as booking_status,
       c.full_name,
       c.email,
       b.travel_start_date,
       b.total_amount,
       p.amount_recorded,
       p.outstanding_balance,
       p.status          as payment_status,
       p.last_payment_date
  from bookings b
  join customers c on c.id = b.customer_id
  left join payments p on p.booking_id = b.id;

-- Bookings that are not ready: outstanding information, incomplete payment,
-- open preparation items or unconfirmed reservations
create or replace view v_bookings_not_ready with (security_invoker = true) as
select b.id,
       b.booking_ref,
       b.status,
       b.travel_start_date,
       c.full_name,
       c.email,
       (coalesce(b.outstanding_information, '') <> '')                      as has_outstanding_information,
       (coalesce(p.status, 'Not Paid') <> 'Fully Paid')                      as payment_incomplete,
       exists (select 1 from preparation_items pi
                where pi.booking_id = b.id and not pi.is_resolved)           as has_open_preparation_items,
       exists (select 1 from reservations r
                where r.booking_id = b.id
                  and r.status not in ('Confirmed','Cancelled'))             as has_unconfirmed_reservations
  from bookings b
  join customers c on c.id = b.customer_id
  left join payments p on p.booking_id = b.id
 where b.status in ('Pending','Awaiting Information','Confirmed')
   and (
         coalesce(b.outstanding_information, '') <> ''
      or coalesce(p.status, 'Not Paid') <> 'Fully Paid'
      or exists (select 1 from preparation_items pi
                  where pi.booking_id = b.id and not pi.is_resolved)
      or exists (select 1 from reservations r
                  where r.booking_id = b.id
                    and r.status not in ('Confirmed','Cancelled'))
       );

-- Trips starting soon (n8n filters on days_until for the preparation reminder)
create or replace view v_upcoming_trips with (security_invoker = true) as
select b.id,
       b.booking_ref,
       b.status,
       b.travel_start_date,
       (b.travel_start_date - current_date) as days_until,
       c.full_name,
       c.email
  from bookings b
  join customers c on c.id = b.customer_id
 where b.status in ('Pending','Confirmed','Awaiting Information')
   and b.travel_start_date >= current_date;

-- Finished trips that have not yet received a feedback request
create or replace view v_trips_needing_feedback with (security_invoker = true) as
select b.id,
       b.booking_ref,
       b.travel_end_date,
       c.full_name,
       c.email
  from bookings b
  join customers c on c.id = b.customer_id
 where b.status in ('Confirmed','Completed')
   and b.travel_end_date < current_date
   and not exists (select 1 from communication_log l
                    where l.booking_id = b.id and l.event_type = 'Feedback request');

-- Dashboards (Component 12): one row each
create or replace view v_dashboard_enquiries with (security_invoker = true) as
select count(*)                                                       as total_enquiries,
       count(*) filter (where status = 'New')                         as new_enquiries,
       count(*) filter (where status in ('Under Review',
                                         'Additional Information Required',
                                         'Quotation Preparation'))    as awaiting_quotation,
       count(*) filter (where status = 'Converted to Booking')        as converted_to_booking
  from enquiries;

create or replace view v_dashboard_bookings with (security_invoker = true) as
select count(*) filter (where status = 'Confirmed')  as confirmed_bookings,
       count(*) filter (where status = 'Pending')    as pending_bookings,
       count(*) filter (where status = 'Cancelled')  as cancelled_bookings,
       count(*) filter (where status in ('Pending','Confirmed','Awaiting Information')
                          and travel_start_date >= current_date) as upcoming_trips
  from bookings;

create or replace view v_dashboard_suppliers with (security_invoker = true) as
select (select count(*) from suppliers where is_active)                                    as total_suppliers,
       (select count(*) from reservations
         where status in ('Requested','Awaiting Confirmation'))                            as reservations_awaiting_confirmation,
       (select count(*) from reservations where status = 'Confirmed')                      as confirmed_arrangements;

create or replace view v_dashboard_operations with (security_invoker = true) as
select (select count(*) from bookings
         where status in ('Pending','Confirmed','Awaiting Information')
           and travel_start_date >= current_date)                                          as upcoming_trips,
       (select count(*) from bookings b
         where b.status in ('Pending','Confirmed','Awaiting Information')
           and b.travel_start_date >= current_date
           and not exists (select 1 from itineraries i
                            where i.booking_id = b.id
                              and exists (select 1 from itinerary_days d
                                           where d.itinerary_id = i.id)))                  as incomplete_itineraries,
       (select count(*) from preparation_items where not is_resolved)                      as outstanding_requirements;

create or replace view v_dashboard_customers with (security_invoker = true) as
select (select count(*) from customers)                                                    as registered_customers,
       (select count(*) from (select customer_id from bookings
                               where status <> 'Cancelled'
                               group by customer_id
                              having count(*) > 1) r)                                      as repeat_customers,
       (select count(*) from bookings where status = 'Completed')                          as completed_trips;


-- Customer history: previous bookings and communication history per customer
-- (Component 2A, Component 12E)
create or replace view v_customer_history with (security_invoker = true) as
select c.id,
       c.customer_ref,
       c.full_name,
       c.email,
       c.phone,
       c.travel_preferences,
       c.created_at                                                   as registered_at,
       coalesce(b.total_bookings, 0)                                  as total_bookings,
       coalesce(b.active_bookings, 0)                                 as active_bookings,
       coalesce(b.completed_trips, 0)                                 as completed_trips,
       (coalesce(b.non_cancelled_bookings, 0) > 1)                    as is_repeat_customer,
       b.booking_refs,
       b.last_travel_date,
       coalesce(e.total_enquiries, 0)                                 as total_enquiries,
       coalesce(m.messages_logged, 0)                                 as messages_logged,
       m.last_contact_at
  from customers c
  left join (
        select customer_id,
               count(*)                                                        as total_bookings,
               count(*) filter (where status in ('Pending','Confirmed','Awaiting Information')) as active_bookings,
               count(*) filter (where status = 'Completed')                    as completed_trips,
               count(*) filter (where status <> 'Cancelled')                   as non_cancelled_bookings,
               string_agg(booking_ref, ', ' order by travel_start_date)        as booking_refs,
               max(travel_start_date)                                          as last_travel_date
          from bookings
         group by customer_id
       ) b on b.customer_id = c.id
  left join (
        select customer_id, count(*) as total_enquiries
          from enquiries
         group by customer_id
       ) e on e.customer_id = c.id
  left join (
        select customer_id, count(*) as messages_logged, max(sent_at) as last_contact_at
          from communication_log
         group by customer_id
       ) m on m.customer_id = c.id;


-- ---------------------------------------------------------------------
-- 16b. Market research views (Component 4), built on scraped_listings.
--      Price views use only listings with a price above 0 and a valid
--      3-letter currency code, and never combine currencies.
--      Duplicates are excluded from analysis (counted in the summary only).
-- ---------------------------------------------------------------------

-- ---------------------------------------------------------------------
-- A. Tidy currency codes on the way in
--    ' usd ' -> USD, '₦' / 'naira' -> NGN, '€' -> EUR, '£' -> GBP,
--    'US$' -> USD, empty -> null. Anything else is kept (upper-case)
--    and shows up as "Invalid currency code" in the flagged views.
--    A bare '$' is NOT guessed (it could be USD, CAD, AUD ...).
-- ---------------------------------------------------------------------
create or replace function scraped_listings_normalize_currency()
returns trigger
language plpgsql
as $$
declare
  v text;
begin
  v := nullif(upper(btrim(new.price_currency)), '');
  v := case
         when v in ('₦', 'NAIRA', 'NAIRAS', 'NGN')          then 'NGN'
         when v in ('US$', 'USD', 'US DOLLAR', 'US DOLLARS') then 'USD'
         when v in ('€', 'EUR', 'EURO', 'EUROS')             then 'EUR'
         when v in ('£', 'GBP', 'POUND', 'POUNDS')           then 'GBP'
         when v in ('R', 'ZAR', 'RAND')                      then 'ZAR'
         when v in ('KSH', 'KSHS', 'KES')                    then 'KES'
         else v
       end;
  new.price_currency := v;
  return new;
end;
$$;

create or replace trigger trg_scraped_listings_currency
  before insert or update of price_currency on scraped_listings
  for each row execute function scraped_listings_normalize_currency();

-- ---------------------------------------------------------------------
-- B. Base view: one cleaned row per listing, with quality flags.
--    The other research views read from this one.
-- ---------------------------------------------------------------------
create or replace view v_research_listings with (security_invoker = true) as
select l.id,
       l.source_name,
       l.source_url,
       coalesce(initcap(nullif(btrim(l.destination_name), '')), 'Unknown')   as destination,
       lower(coalesce(nullif(btrim(l.destination_name), ''), 'Unknown'))     as destination_key,
       nullif(btrim(l.country_location), '')                                  as country_location,
       nullif(btrim(l.package_name), '')                                      as package_name,
       coalesce(nullif(btrim(l.experience_category), ''), 'Uncategorised')    as package_type,
       l.advertised_price,
       l.price_currency,
       (l.advertised_price is not null and l.advertised_price > 0)            as has_price,
       (l.price_currency ~ '^[A-Z]{3}$')                                      as has_valid_currency,
       (l.advertised_price is not null and l.advertised_price > 0
        and coalesce(l.price_currency ~ '^[A-Z]{3}$', false))                 as price_usable,
       l.duration_text,
       l.included_activities,
       l.accommodation_info,
       case
         when l.accommodation_info is null or btrim(l.accommodation_info) = '' then 'Not stated'
         when l.accommodation_info ~* 'tent|camp'                              then 'Tented camp'
         when l.accommodation_info ~* 'lodge'                                  then 'Lodge'
         when l.accommodation_info ~* 'resort'                                 then 'Resort'
         when l.accommodation_info ~* 'riad'                                   then 'Riad'
         when l.accommodation_info ~* 'villa'                                  then 'Villa'
         when l.accommodation_info ~* 'apartment|self[- ]catering'            then 'Apartment'
         when l.accommodation_info ~* 'guest ?house|b ?& ?b|bed and breakfast' then 'Guesthouse / B&B'
         when l.accommodation_info ~* 'hostel'                                 then 'Hostel'
         when l.accommodation_info ~* 'hotel'                                  then 'Hotel'
         else 'Other'
       end                                                                     as accommodation_type,
       l.ai_summary,
       l.date_collected,
       (l.date_collected at time zone 'Africa/Lagos')::date                   as collected_on,
       l.is_duplicate,
       l.duplicate_of,
       -- Quality flags (a listing is "flagged" if any of these is true)
       (l.destination_name is null or btrim(l.destination_name) = '')         as flag_missing_destination,
       (l.advertised_price is null or l.advertised_price <= 0)                as flag_missing_price,
       (l.advertised_price > 0 and l.price_currency is null)                  as flag_missing_currency,
       (l.price_currency is not null and l.price_currency !~ '^[A-Z]{3}$')    as flag_invalid_currency
  from scraped_listings l;


-- ---------------------------------------------------------------------
-- C. Most advertised destinations (unique listings only)
-- ---------------------------------------------------------------------
create or replace view v_research_top_destinations with (security_invoker = true) as
select min(destination)                                   as destination,
       string_agg(distinct country_location, ', ')        as country_location,
       count(*)                                           as listings,
       count(distinct source_name)                        as sources,
       count(*) filter (where price_usable)               as listings_with_price,
       string_agg(distinct package_type, ', ')            as package_types,
       min(date_collected)                                as first_collected,
       max(date_collected)                                as last_collected
  from v_research_listings
 where not is_duplicate
 group by destination_key
 order by listings desc, destination;


-- ---------------------------------------------------------------------
-- D. Advertised price ranges by destination and package type,
--    one row per currency. package_type = 'All types' is the
--    destination total for that currency.
-- ---------------------------------------------------------------------
create or replace view v_research_price_ranges with (security_invoker = true) as
select min(destination)                                              as destination,
       case when grouping(package_type) = 1 then 'All types'
            else package_type end                                    as package_type,
       price_currency                                                as currency,
       count(*)                                                      as priced_listings,
       min(advertised_price)                                         as min_price,
       max(advertised_price)                                         as max_price,
       round(avg(advertised_price), 2)                               as avg_price,
       round(percentile_cont(0.5) within group (order by advertised_price)::numeric, 2) as median_price
  from v_research_listings
 where not is_duplicate
   and price_usable
 group by grouping sets ((destination_key, package_type, price_currency),
                         (destination_key, price_currency))
 order by min(destination), currency, grouping(package_type) desc, package_type;


-- ---------------------------------------------------------------------
-- E. Experience categories, and common experiences (activities)
--    included_activities is split on commas, semicolons and " and ".
-- ---------------------------------------------------------------------
create or replace view v_research_experience_categories with (security_invoker = true) as
select package_type                       as experience_category,
       count(*)                           as listings,
       count(distinct destination_key)    as destinations,
       string_agg(distinct destination, ', ') as destination_list
  from v_research_listings
 where not is_duplicate
 group by package_type
 order by listings desc, experience_category;

create or replace view v_research_common_experiences with (security_invoker = true) as
select initcap(min(a.activity))           as experience,
       count(distinct l.id)               as listings,
       count(distinct l.destination_key)  as destinations,
       string_agg(distinct l.destination, ', ') as destination_list
  from v_research_listings l
  cross join lateral (
        select lower(btrim(x)) as activity
          from regexp_split_to_table(coalesce(l.included_activities, ''), '\s*(,|;|\yand\y)\s*', 'i') as x
       ) a
 where not l.is_duplicate
   and a.activity <> ''
 group by a.activity
 order by listings desc, experience;


-- ---------------------------------------------------------------------
-- F. Accommodation trends (types detected from accommodation_info text)
-- ---------------------------------------------------------------------
create or replace view v_research_accommodation_trends with (security_invoker = true) as
select accommodation_type,
       count(*)                                as listings,
       count(distinct destination_key)         as destinations,
       string_agg(distinct destination, ', ')  as destination_list
  from v_research_listings
 where not is_duplicate
 group by accommodation_type
 order by listings desc, accommodation_type;


-- ---------------------------------------------------------------------
-- G. Listings collected over time (per day, Africa/Lagos time)
-- ---------------------------------------------------------------------
create or replace view v_research_collection_timeline with (security_invoker = true) as
select collected_on,
       count(*)                                  as listings_collected,
       count(*) filter (where not is_duplicate)  as unique_listings,
       count(*) filter (where is_duplicate)      as duplicates,
       count(distinct source_name)               as sources,
       count(distinct destination_key)           as destinations
  from v_research_listings
 group by collected_on
 order by collected_on;


-- ---------------------------------------------------------------------
-- H. Totals, duplicates and flagged listings (one row)
--    flagged = unique listings with at least one quality issue
-- ---------------------------------------------------------------------
create or replace view v_research_summary with (security_invoker = true) as
select count(*)                                                        as total_listings,
       count(*) filter (where not is_duplicate)                        as unique_listings,
       count(*) filter (where is_duplicate)                            as duplicate_listings,
       count(*) filter (where not is_duplicate and (flag_missing_destination or flag_missing_price
                                                    or flag_missing_currency or flag_invalid_currency))
                                                                       as flagged_listings,
       count(*) filter (where not is_duplicate and flag_missing_destination) as missing_destination,
       count(*) filter (where not is_duplicate and flag_missing_price)       as missing_price,
       count(*) filter (where not is_duplicate and flag_missing_currency)    as missing_currency,
       count(*) filter (where not is_duplicate and flag_invalid_currency)    as invalid_currency,
       count(distinct source_name)                                     as sources,
       count(distinct destination_key) filter (where not is_duplicate) as destinations,
       count(distinct price_currency) filter (where price_usable and not is_duplicate) as currencies,
       min(date_collected)                                             as first_collected,
       max(date_collected)                                             as last_collected
  from v_research_listings;

-- The flagged listings themselves, with the reasons, for review
create or replace view v_research_flagged_listings with (security_invoker = true) as
select id,
       source_name,
       source_url,
       destination,
       package_name,
       advertised_price,
       price_currency,
       date_collected,
       concat_ws(', ',
         case when flag_missing_destination then 'Missing destination' end,
         case when flag_missing_price       then 'Missing price' end,
         case when flag_missing_currency    then 'Missing currency' end,
         case when flag_invalid_currency    then 'Invalid currency code' end) as reasons
  from v_research_listings
 where not is_duplicate
   and (flag_missing_destination or flag_missing_price or flag_missing_currency or flag_invalid_currency)
 order by date_collected desc;


-- ---------------------------------------------------------------------
-- I. Recent collection activity per source (last 7 days)
-- ---------------------------------------------------------------------
create or replace view v_research_recent_activity with (security_invoker = true) as
select coalesce(source_name, 'Unknown source')                               as source_name,
       max(date_collected)                                                   as last_collected,
       count(*) filter (where date_collected >= now() - interval '7 days')   as listings_last_7_days,
       count(*) filter (where date_collected >= now() - interval '7 days'
                          and is_duplicate)                                  as duplicates_last_7_days,
       count(*)                                                              as listings_all_time
  from v_research_listings
 group by coalesce(source_name, 'Unknown source')
 order by last_collected desc;


-- ---------------------------------------------------------------------
-- 17. Row Level Security
--     * Staff (logged-in users) get full access to every table.
--     * The public website (anon) may only READ the catalogue:
--       destinations, Open packages and their departures.
--     * n8n uses the service role key, which bypasses RLS. Never put that key
--       in the website.
--     NOTE: if customers can also log in, replace "authenticated" with a
--     check against the staff table before going live.
-- ---------------------------------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array['staff','customers','destinations','packages','package_departures',
                           'group_trips','group_participants','enquiries','enquiry_notes',
                           'quotations','bookings','payments','payment_entries','suppliers',
                           'reservations','itineraries','itinerary_days','preparation_items',
                           'support_tickets','trip_issues','scraped_listings','communication_log']
  loop
    execute format('alter table %I enable row level security', t);
    execute format(
      'create policy %I on %I for all to authenticated using (true) with check (true)',
      'staff_full_access_' || t, t);
  end loop;
end;
$$;

create policy public_read_destinations on destinations
  for select to anon using (true);
create policy public_read_open_packages on packages
  for select to anon using (status = 'Open');
create policy public_read_departures on package_departures
  for select to anon using (status in ('Open','Full'));
-- Market research data (Component 4) is public listing information, readable by the research dashboard
create policy travelmate_public_read_scraped_listings on scraped_listings
  for select to anon using (true);


-- ---------------------------------------------------------------------
-- 18. Data API access (this project does not grant it automatically)
-- --------------------------------------------------------------------- (this project does not grant it automatically)
grant usage on schema public to anon, authenticated, service_role;

-- n8n (service_role)
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on all functions in schema public to service_role;
alter default privileges in schema public grant all on tables to service_role;
alter default privileges in schema public grant all on sequences to service_role;
alter default privileges in schema public grant execute on functions to service_role;

-- Website visitors: read only the public tables (RLS policies above limit the rows)
grant select on destinations, packages, package_departures, scraped_listings to anon;
-- Public research dashboard (Component 4)
grant select on v_research_listings, v_research_top_destinations, v_research_price_ranges,
                v_research_experience_categories, v_research_common_experiences,
                v_research_accommodation_trends, v_research_collection_timeline,
                v_research_summary, v_research_flagged_listings, v_research_recent_activity
   to anon;

-- Logged-in staff: access is still limited by the row-level security policies
grant all on all tables in schema public to authenticated;
grant all on all sequences in schema public to authenticated;

-- Business functions: only staff and n8n may call them (not website visitors)
revoke execute on function convert_quotation_to_booking(bigint) from public, anon;
revoke execute on function expire_quotations()                  from public, anon;
grant  execute on function convert_quotation_to_booking(bigint) to authenticated, service_role;
grant  execute on function expire_quotations()                  to authenticated, service_role;
revoke execute on function is_authorized_payment_staff()        from public, anon;
grant  execute on function is_authorized_payment_staff()        to authenticated, service_role;

commit;

-- =====================================================================
-- End of schema.sql
-- =====================================================================
