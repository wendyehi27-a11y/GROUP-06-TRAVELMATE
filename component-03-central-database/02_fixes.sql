-- =====================================================================
-- TravelMate (Group 06) - 02_fixes.sql
-- Component 3 (Central Database) - run AFTER schema.sql and seed.sql.
-- Supabase > SQL Editor > New query > paste this whole file > Run.
--
-- Safe to run more than once: every change checks whether it already exists.
-- Everything runs in one transaction, so if any part fails, nothing is changed.
--
-- What this file adds or changes:
--   Fix 1. Bookings no longer need a package (Customised Travel, Accommodation,
--          Transport). Capacity rules still apply when a package departure is used.
--   Fix 2. convert_quotation_to_booking(): turns an Accepted quotation into a booking.
--   Fix 3. expire_quotations(): marks quotations past their validity date as Expired.
--   Fix 4. communication_log can link to quotations, payments, reservations and
--          support tickets (so Component 11 can avoid duplicate messages).
--   Fix 5. v_customer_history: previous bookings and communication history per customer.
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- Fix 1. Bookings without a package
-- ---------------------------------------------------------------------
alter table bookings alter column package_id   drop not null;
alter table bookings alter column departure_id drop not null;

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


-- ---------------------------------------------------------------------
-- Fix 2. Convert an Accepted quotation into a booking (Component 6C)
--   Usage (SQL):     select * from convert_quotation_to_booking(1);
--   Usage (n8n / Lovable): call the Supabase RPC "convert_quotation_to_booking"
--                          with {"p_quotation_id": 1}
--   * Only quotations with status Accepted can be converted.
--   * Calling it twice for the same quotation returns the existing booking
--     instead of creating a second one (safe for n8n retries).
--   * The booking copies customer, package, departure, dates, travellers and
--     the quotation total. Its payment record is created automatically.
--   * Capacity is checked by the bookings rules (Fix 1).
--   * The linked enquiry is set to Converted to Booking.
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Fix 3. Expire quotations past their validity date (Component 6B)
--   Run daily from an n8n Schedule Trigger:
--     Supabase RPC "expire_quotations" (no parameters)
--   Returns the number of quotations changed to Expired.
-- ---------------------------------------------------------------------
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

-- Only staff and n8n may call the new functions (not website visitors)
revoke execute on function convert_quotation_to_booking(bigint) from public, anon;
revoke execute on function expire_quotations()                  from public, anon;
grant  execute on function convert_quotation_to_booking(bigint) to authenticated, service_role;
grant  execute on function expire_quotations()                  to authenticated, service_role;


-- ---------------------------------------------------------------------
-- Fix 4. More links on the communication log (Component 11)
-- ---------------------------------------------------------------------
alter table communication_log
  add column if not exists quotation_id      bigint references quotations(id)
                                             on update cascade on delete set null,
  add column if not exists payment_id        bigint references payments(id)
                                             on update cascade on delete set null,
  add column if not exists reservation_id    bigint references reservations(id)
                                             on update cascade on delete set null,
  add column if not exists support_ticket_id bigint references support_tickets(id)
                                             on update cascade on delete set null;

create index if not exists idx_comm_log_enquiry     on communication_log (enquiry_id, event_type);
create index if not exists idx_comm_log_quotation   on communication_log (quotation_id, event_type);
create index if not exists idx_comm_log_payment     on communication_log (payment_id, event_type);
create index if not exists idx_comm_log_reservation on communication_log (reservation_id, event_type);
create index if not exists idx_comm_log_ticket      on communication_log (support_ticket_id, event_type);


-- ---------------------------------------------------------------------
-- Fix 5. Customer history (Component 2A: previous bookings and
--        communication history; Component 12E: customer dashboard)
-- ---------------------------------------------------------------------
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

commit;

-- =====================================================================
-- End of 02_fixes.sql
-- =====================================================================
