-- =====================================================================
-- Component 9 – Travel Itinerary Management: verification script
-- Read-only by default. Safe to run any time. Does NOT modify data.
-- Run AFTER component_9_seed.sql and AFTER executing the workflows.
--
-- Sections A–E are SELECTs only. Section F is commented-out cleanup.
-- =====================================================================

-- ---------------------------------------------------------------------
-- A. Orphan checks — every count should be 0.
--    Catches the case where Workflow 3 returned no id, so Workflow 4
--    silently skipped a booking's days.
-- ---------------------------------------------------------------------
select 'orphan itineraries' as check_name, count(*) as count
  from itineraries i
 where not exists (select 1 from bookings b where b.id = i.booking_id)
union all
select 'orphan itinerary_days', count(*)
  from itinerary_days d
 where not exists (select 1 from itineraries i where i.id = d.itinerary_id)
union all
select 'orphan preparation_items', count(*)
  from preparation_items p
 where not exists (select 1 from bookings b where b.id = p.booking_id);

-- ---------------------------------------------------------------------
-- B. Coverage — confirmed bookings vs. confirmed bookings that already
--    have an itinerary. "to_build" should shrink after running WF2–WF5.
-- ---------------------------------------------------------------------
select
  count(*) filter (where status = 'Confirmed')                        as confirmed_bookings,
  count(*) filter (where status = 'Confirmed'
                   and exists (select 1 from itineraries i
                                where i.booking_id = bookings.id))     as with_itinerary,
  count(*) filter (where status = 'Confirmed'
                   and not exists (select 1 from itineraries i
                                    where i.booking_id = bookings.id)) as to_build
  from bookings;

-- ---------------------------------------------------------------------
-- C. Duplicate checks — all counts should be 0 if WF3/4/5 behaved.
--    The preparation_items check is the important one: the schema has
--    no UNIQUE constraint there, so this is the only guard.
-- ---------------------------------------------------------------------
select 'duplicate itinerary per booking' as check_name, count(*) as count
  from (select booking_id from itineraries
         group by booking_id having count(*) > 1) t
union all
select 'duplicate day per itinerary', count(*)
  from (select itinerary_id, day_number from itinerary_days
         group by itinerary_id, day_number having count(*) > 1) t
union all
select 'duplicate preparation item', count(*)
  from (select booking_id, item_type, description
          from preparation_items
         group by booking_id, item_type, description
        having count(*) > 1) t;

-- ---------------------------------------------------------------------
-- D. Day-count sanity — every itinerary's day count should equal
--    (travel_end_date - travel_start_date + 1). Mismatches are bugs.
-- ---------------------------------------------------------------------
select i.id as itinerary_id,
       i.booking_id,
       (i.travel_end_date - i.travel_start_date + 1) as expected_days,
       count(d.id) as actual_days
  from itineraries i
  left join itinerary_days d on d.itinerary_id = i.id
 where i.travel_start_date is not null
   and i.travel_end_date   is not null
 group by i.id, i.booking_id, i.travel_start_date, i.travel_end_date
having count(d.id) <> (i.travel_end_date - i.travel_start_date + 1);

-- ---------------------------------------------------------------------
-- E. Dashboard view check — Component 12 reads this view.
--    incomplete_itineraries should be 0 after a successful run.
-- ---------------------------------------------------------------------
select incomplete_itineraries, outstanding_requirements
  from v_dashboard_operations;

-- ---------------------------------------------------------------------
-- F. Cleanup helpers (commented out — DESTRUCTIVE if uncommented).
--    Only removes bookings whose outstanding_information marks them as
--    Component 9 demo data. Run in a transaction and review before commit.
-- ---------------------------------------------------------------------
-- begin;
-- delete from preparation_items
--  where booking_id in (select id from bookings
--                        where outstanding_information
--                              = 'Component 9 demo booking. Safe to delete.');
-- delete from itinerary_days
--  where itinerary_id in (select i.id from itineraries i
--                          join bookings b on b.id = i.booking_id
--                         where b.outstanding_information
--                               = 'Component 9 demo booking. Safe to delete.');
-- delete from itineraries
--  where booking_id in (select id from bookings
--                        where outstanding_information
--                              = 'Component 9 demo booking. Safe to delete.');
-- delete from reservations
--  where booking_id in (select id from bookings
--                        where outstanding_information
--                              = 'Component 9 demo booking. Safe to delete.');
-- delete from bookings
--  where outstanding_information = 'Component 9 demo booking. Safe to delete.';
-- commit;

-- ---------------------------------------------------------------------
-- G. Demo-booking results — compare with README "Expected Outputs".
--    Expected: A = 1/4/1, B = 1/7/3, C = 1/6/1.
-- ---------------------------------------------------------------------
select b.id as booking_id,
       count(distinct i.id) as itineraries,
       count(distinct d.id) as days,
       count(distinct p.id) as prep_items
  from bookings b
  left join itineraries i       on i.booking_id = b.id
  left join itinerary_days d    on d.itinerary_id = i.id
  left join preparation_items p on p.booking_id = b.id
 where b.outstanding_information = 'Component 9 demo booking. Safe to delete.'
 group by b.id
 order by b.id;