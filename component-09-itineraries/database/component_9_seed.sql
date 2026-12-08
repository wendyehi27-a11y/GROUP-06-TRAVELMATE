-- =====================================================================
-- Component 9 – TravelMate – component_9_seed.sql
-- Travel Itinerary Management: demo data for verifying the workflows.
--
-- SIMULATED DATA ONLY. No real customers, no real payments.
-- Uses customers, packages, departures, suppliers and reservations that
-- were created by the existing seed.sql. Does NOT create new customers
-- or new suppliers.
--
-- SAFE TO RE-RUN:
--   A sentinel row on bookings.outstanding_information marks every demo
--   booking this script creates. If any sentinel row already exists, the
--   script raises NOTICE and changes nothing.
--
-- WHAT IT CREATES:
--   * Booking A  – Confirmed, no package, no departure, no reservations.
--                  Exercises TC-03 (missing package) and TC-05 (no
--                  destination). Produces at least one Other prep item
--                  only if the customer has no phone (they do), so this
--                  case produces zero prep items by itself.
--   * Booking B  – Confirmed, package + departure, one reservation in
--                  status 'Requested' plus one in 'Rejected'.
--                  Exercises TC-01, TC-04 and TC-06.
--   * Booking C  – Confirmed, package + departure, no reservations.
--                  Exercises TC-01 clean path.
--
--   Three bookings total, chosen so that TC-07 (multiple bookings in one
--   run) is testable without touching the existing seed.sql data.
--
-- DO NOT EDIT THE SENTINEL STRING without also updating the verify script
-- (database/component_9_verify.sql section F).
-- =====================================================================

begin;

do $$
declare
  v_sentinel        constant text := 'Component 9 demo booking. Safe to delete.';
  v_customer_tolu   bigint;
  v_customer_ngozi  bigint;
  v_pkg_capetown    bigint;
  v_pkg_zanzibar    bigint;
  v_dep_capetown    bigint;
  v_dep_zanzibar    bigint;
  v_supplier_coach  bigint;
  v_supplier_guides bigint;
  v_booking_a       bigint;
  v_booking_b       bigint;
  v_booking_c       bigint;
  v_existing        integer;
begin
  -- -------------------------------------------------------------------
  -- 0. Sentinel guard — abort quietly if this script has already run.
  -- -------------------------------------------------------------------
  select count(*) into v_existing
    from bookings
   where outstanding_information = v_sentinel;

  if v_existing > 0 then
    raise notice
      'Component 9 demo data already present (% sentinel booking(s) found). Nothing changed.',
      v_existing;
    return;
  end if;

  -- -------------------------------------------------------------------
  -- 1. Resolve catalogue rows created by seed.sql.
  --    If any are missing, fail loudly — do not create substitutes.
  -- -------------------------------------------------------------------
  select id into v_customer_tolu
    from customers where email = 'tolu.bakare@example.com' limit 1;

  select id into v_customer_ngozi
    from customers where email = 'ngozi.eze@example.com' limit 1;

  select p.id, pd.id
    into v_pkg_capetown, v_dep_capetown
    from packages p
    join package_departures pd on pd.package_id = p.id
   where p.name = 'Cape Town Discovery'
     and pd.start_date = date '2027-04-09'
   limit 1;

  select p.id, pd.id
    into v_pkg_zanzibar, v_dep_zanzibar
    from packages p
    join package_departures pd on pd.package_id = p.id
   where p.name = 'Zanzibar Beach Escape'
     and pd.start_date = date '2027-03-12'
   limit 1;

  select id into v_supplier_coach
    from suppliers where name = 'Cape Coach Lines (sample)' limit 1;

  select id into v_supplier_guides
    from suppliers where name = 'Mara Guides Collective (sample)' limit 1;

  if v_customer_tolu   is null or v_customer_ngozi  is null
     or v_pkg_capetown  is null or v_dep_capetown   is null
     or v_pkg_zanzibar  is null or v_dep_zanzibar   is null
     or v_supplier_coach is null or v_supplier_guides is null
  then
    raise exception
      'Catalogue data from seed.sql is missing. '
      'Run schema.sql and seed.sql first, then re-run this script.';
  end if;

  -- -------------------------------------------------------------------
  -- 2. Booking A — Confirmed, customised (no package, no departure).
  --    Exercises TC-03 (missing package) and TC-05 (no destination).
  --    The bookings_capacity_guard trigger requires travel_start_date
  --    when departure_id is null, so we supply it.
  -- -------------------------------------------------------------------
  insert into bookings (
    customer_id,
    package_id,
    departure_id,
    travel_start_date,
    travel_end_date,
    number_of_travellers,
    total_amount,
    status,
    outstanding_information
  ) values (
    v_customer_tolu,
    null,
    null,
    date '2027-05-10',
    date '2027-05-13',
    1,
    900000,
    'Confirmed',
    v_sentinel
  )
  returning id into v_booking_a;

  -- -------------------------------------------------------------------
  -- 3. Booking B — Confirmed, package + departure, two reservations.
  --    One reservation is 'Requested' (unconfirmed), one is 'Rejected'.
  --    Exercises TC-01, TC-04 and TC-06.
  -- -------------------------------------------------------------------
  insert into bookings (
    customer_id,
    package_id,
    departure_id,
    number_of_travellers,
    total_amount,
    status,
    outstanding_information
  ) values (
    v_customer_tolu,
    v_pkg_capetown,
    v_dep_capetown,
    2,
    4700000,
    'Confirmed',
    v_sentinel
  )
  returning id into v_booking_b;

  insert into reservations (
    booking_id,
    supplier_id,
    service_required,
    reservation_date,
    status,
    responsible_staff_id,
    requested_at
  ) values (
    v_booking_b,
    v_supplier_coach,
    'Airport transfers for 2 (arrival and departure)',
    date '2027-04-09',
    'Requested',
    null,
    now()
  );

  insert into reservations (
    booking_id,
    supplier_id,
    service_required,
    reservation_date,
    status,
    responsible_staff_id,
    requested_at
  ) values (
    v_booking_b,
    v_supplier_guides,
    'Licensed guide for the Table Mountain day',
    date '2027-04-09',
    'Rejected',
    null,
    now() - interval '1 day'
  );

  -- -------------------------------------------------------------------
  -- 4. Booking C — Confirmed, package + departure, no reservations.
  --    Clean TC-01 path. Ensures at least one itinerary is created with
  --    zero preparation items (proves the prep pipeline does not invent
  --    items when nothing is missing).
  -- -------------------------------------------------------------------
  insert into bookings (
    customer_id,
    package_id,
    departure_id,
    number_of_travellers,
    total_amount,
    status,
    outstanding_information
  ) values (
    v_customer_ngozi,
    v_pkg_zanzibar,
    v_dep_zanzibar,
    2,
    2900000,
    'Confirmed',
    v_sentinel
  )
  returning id into v_booking_c;

  -- -------------------------------------------------------------------
  -- 5. Report what was created.
  -- -------------------------------------------------------------------
  raise notice
    'Component 9 demo data inserted: booking A = %, booking B = % (with 2 reservations), booking C = %.',
    v_booking_a, v_booking_b, v_booking_c;
  raise notice
    'Run the workflows, then run database/component_9_verify.sql to confirm.';
  raise notice
    'To remove this demo data later, uncomment section F of component_9_verify.sql.';

end;
$$;

commit;

-- =====================================================================
-- End of component_9_seed.sql
-- =====================================================================