# Testing and Troubleshooting

> **Author:** <Ani Ugwumsinachi> · **Group:** 06 · **Component:** 9 of 12

This document covers (1) how to verify the component works, (2) the test
cases to run against a Supabase project that already has `schema.sql` and
`seed.sql` applied, and (3) the errors you are most likely to hit and how to
resolve them.

All commands assume:

- You are at the repo root (the folder that contains `component-9-travel-itinerary-management/`).
- `docker-compose.yml` is at that root.
- Your `.env` (gitignored) contains `SUPABASE_URL` and `N8N_RUNNERS_AUTH_TOKEN`.
- n8n is reachable at `http://localhost:5678`.

---

## 1. Test cases

Each case is self-contained. `WFn` means the workflow file
`workflows/0n-*.json`. After every run, inspect the relevant Supabase
table(s) in Supabase Studio → Table editor, or via SQL.

### TC-01 — New confirmed booking without an itinerary

**Arrange**
- A `bookings` row with `status = 'Confirmed'` and non-null `travel_start_date`.
- No `itineraries` row for that booking.

**Act**
- Run WF2 → WF3 → WF4 → WF5 in n8n (Execute Workflow on each, in order).

**Expect**
- `itineraries`: exactly 1 new row for that booking. `booking_id` matches.
- `itinerary_days`: exactly `(travel_end_date - travel_start_date + 1)` rows,
  `day_number` running 1..N, no gaps.
- `preparation_items`: 0 or more rows; no duplicates for the same
  `(booking_id, item_type, description)`.

**SQL to confirm**
```sql
select i.id, i.booking_id, i.destination_id,
       (select count(*) from itinerary_days d where d.itinerary_id = i.id) as days,
       (select count(*) from preparation_items p where p.booking_id = i.booking_id) as prep
  from itineraries i
 where i.booking_id = <booking_id>;