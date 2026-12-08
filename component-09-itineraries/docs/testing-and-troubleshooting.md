# Testing and Troubleshooting

> **Author:** Ani Ugwumsinachi · **Group:** 06 · **Component:** 9 of 12

This document covers (1) the test cases for the component, run against a
Supabase project that already has `schema.sql` and `seed.sql` applied, and
(2) the errors you are most likely to hit.

Assumptions:

- `.env` (gitignored) contains `SUPABASE_URL` and `N8N_RUNNERS_AUTH_TOKEN`.
- n8n is reachable at `http://localhost:5678` and WF1 is wired to WF2–WF5.
- The demo bookings A, B and C come from `database/component_9_seed.sql`.

**Every test is run by executing Workflow 1 only.**

## 1. Test cases

| ID | Scenario | Booking | Expected result |
|---|---|---|---|
| TC-01 | Confirmed booking with a package, no itinerary yet | C | 1 itinerary, 6 days, 1 prep item |
| TC-02 | Re-run after a successful run | A, B, C | No new rows; no duplicates |
| TC-03 | Booking with no package | A | Itinerary created; `accommodation` and `destination_id` are null |
| TC-04 | Reservation in `Requested` status | B | One `Unconfirmed Reservation` item |
| TC-05 | Booking with no destination | A | `destination_id` is null; no error |
| TC-06 | Reservation in `Rejected` status | B | One `Unconfirmed Reservation` item mentioning `Rejected` |
| TC-07 | Several bookings in one run | A, B, C | 3 itineraries, 17 days, 5 prep items in total |

Expected per-booking results for the demo data:

| Booking | Itineraries | Days | Preparation items |
|---|---:|---:|---:|
| A – No package | 1 | 4 | 1 |
| B – Cape Town | 1 | 7 | 3 |
| C – Zanzibar | 1 | 6 | 1 |

The demo bookings' sentinel text (`Component 9 demo booking. Safe to delete.`)
becomes an `Incomplete Travel Instructions` item on every demo booking. This is
expected.

### TC-01 — New confirmed booking without an itinerary

**Arrange:** a `Confirmed` booking with a non-null `travel_start_date` and no `itineraries` row.
**Act:** execute WF1.
**Expect:** exactly 1 new `itineraries` row; `itinerary_days` rows numbered 1..N
where N = `travel_end_date - travel_start_date + 1`; no duplicate preparation items.

```sql
select i.id, i.booking_id, i.destination_id,
       (select count(*) from itinerary_days d where d.itinerary_id = i.id) as days,
       (select count(*) from preparation_items p where p.booking_id = i.booking_id) as prep
  from itineraries i
 where i.booking_id = <booking_id>;
```

### TC-02 — Idempotent re-run

**Arrange:** TC-07 has completed.
**Act:** execute WF1 again.
**Expect:** the Run Summary lists all three bookings under `skipped_existing`; row
counts are unchanged; sections A and C of `component_9_verify.sql` return 0.

### TC-03 / TC-05 — Missing package and destination (Booking A)

**Expect:** the itinerary exists with `destination_id`, `accommodation` and
`transport_information` null; 4 days numbered 1..4 titled Arrival, Day 2, Day 3, Departure.

```sql
select destination_id, accommodation, transport_information
  from itineraries where booking_id = <booking_a_id>;
```

### TC-04 / TC-06 — Unconfirmed and rejected reservations (Booking B)

**Expect:** 3 preparation items: the sentinel instruction item, one
`Unconfirmed Reservation` for the airport transfers (`Requested`) and one for the
guide (`Rejected`).

```sql
select item_type, description
  from preparation_items where booking_id = <booking_b_id> order by id;
```

### TC-07 — Multiple bookings in one run

**Act:** execute WF1 once with A, B and C unprocessed.
**Expect:** the totals in the table above. Section G of `component_9_verify.sql` shows the per-booking breakdown.

## 2. Troubleshooting

| Issue | Possible solution |
|---|---|
| `401 Unauthorized` | Check the `Supabase Service Role` credential: both `Authorization` and `apikey` for legacy keys, or `apikey` only for `sb_secret_…` keys. A publishable/anon key cannot write these tables. |
| `409 duplicate key` on `/itineraries` | Check `Prefer: resolution=merge-duplicates` and that the URL includes `?on_conflict=booking_id`. |
| `409 duplicate key` on `/itinerary_days` | Check `Prefer: resolution=ignore-duplicates`. |
| Workflow 3 returns no `id` | Confirm `return=representation` is in the `Prefer` header. |
| `400` on the fetch | An embedded column name in `select` is misspelled. |
| "Workflow not found" in WF1 | A `REPLACE_WITH_WFn_ID` placeholder is still set. |
| Python node: `_items` is not defined | Set the Code node language to Python (Native), mode Run Once for All Items. |
| Python node: import blocked | Add `N8N_RUNNERS_STDLIB_ALLOW=datetime` to the runner service. |
| Python runner connection fails | Check `N8N_RUNNERS_MODE=external` and matching `N8N_RUNNERS_AUTH_TOKEN` in both services. |
| `$env` access denied | Set `N8N_BLOCK_ENV_ACCESS_IN_NODE=false` on n8n. |
| Nothing happens after WF1's filter | All confirmed bookings already have itineraries (expected). |
| Verify section D lists a mismatch | The booking's dates changed after the itinerary was built; delete that itinerary and its days, then re-run WF1. |
