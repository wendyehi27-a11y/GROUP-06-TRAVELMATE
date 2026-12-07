# Database Documentation

Component 9 uses exactly these tables from `schema.sql`.

## `itineraries`

| Column | Used by C9 | Notes |
|---|---|---|
| `id` | Workflow 3 output → 4 | bigint identity |
| `itinerary_ref` | (auto) | default `ITN-00001` |
| `booking_id` **UNIQUE** | key column | `ON DELETE CASCADE` |
| `group_trip_id` | Workflow 2 → 3 | nullable |
| `destination_id` | Workflow 2 → 3 | nullable |
| `travel_start_date`, `travel_end_date` | Workflow 2 → 3 | date |
| `accommodation` | Workflow 2 → 3 | text |
| `transport_information` | Workflow 2 → 3 | text |
| `tour_guide_supplier_id` | Workflow 2 → 3 | FK → suppliers |
| `tour_guide_details` | Workflow 2 → 3 | text |
| `important_instructions` | Workflow 2 → 3 | text |
| `version` | Workflow 2 → 3 | integer default 1 |
| `last_shared_at` | (not set) | Component 11 |

**Why `booking_id` is UNIQUE:** the entire duplicate-prevention strategy of
Component 9 rests on it. Workflow 3's `Prefer: resolution=merge-duplicates`
inserts new rows and returns existing ones, so re-running is safe.

## `itinerary_days`

| Column | Used by C9 | Notes |
|---|---|---|
| `id` | output only | |
| `itinerary_id` | Workflow 4 | FK → itineraries, `ON DELETE CASCADE` |
| `day_number` | Workflow 2 → 4 | integer, `UNIQUE(itinerary_id, day_number)` |
| `day_date` | Workflow 2 → 4 | date |
| `title` | Workflow 2 → 4 | text |
| `activities` | Workflow 2 → 4 | text |
| `accommodation` | Workflow 2 → 4 | text |
| `transport_notes` | Workflow 2 → 4 | text |

## `preparation_items`

| Column | Used by C9 | Notes |
|---|---|---|
| `id` | output only | |
| `booking_id` | Workflow 5 | FK → bookings, `ON DELETE CASCADE` |
| `item_type` | Workflow 2 → 5 | CHECK: `Missing Registration Information`, `Outstanding Documents`, `Unconfirmed Reservation`, `Incomplete Travel Instructions`, `Other` |
| `description` | Workflow 2 → 5 | text |
| `is_resolved` | (not set; defaults false) | |
| `created_at` | (auto) | |
| `resolved_at` | (not set) | |

## Supporting source columns (read only)

- `bookings`: `id, booking_ref, customer_id, package_id, departure_id, group_trip_id, travel_start_date, travel_end_date, number_of_travellers, outstanding_information, status`
- `customers`: `id, full_name, email, phone`
- `packages`: `id, name, duration_days, accommodation_details, included_activities`
- `destinations`: `id, name, country`
- `reservations`: `id, booking_id, supplier_id, service_required, status`
- `suppliers`: `id, name, category, services_offered`

## Existing views C9 can support

- `v_dashboard_operations.incomplete_itineraries` counts confirmed bookings
  whose itinerary has zero days — Workflow 4's idempotent insert keeps that
  count at zero after a successful run.
- `v_bookings_not_ready` surfaces `preparation_items` — Workflow 5 supplies them.

## RLS and access

- Only the `service_role` key can read or write these tables (n8n).
- `authenticated` staff can also read; Component 9 does not add policies.
- The website (`anon`) cannot see itineraries or preparation items.

## `database/component_9_seed.sql`

Adds **simulated** confirmed bookings that have no itinerary, with at least
one missing optional relationship per case (no package, no supplier, etc.).
The script is safe to re-run because it wraps everything in a `do` block
that first checks for a per-script sentinel row and raises to abort if it
has already run.

See the file for the exact SQL.

Note on database triggers: Running this script inserts new bookings and reservations. The existing database schema includes triggers that automatically create payments records for new bookings, and database webhooks (Component 11) may send Telegram alerts for new reservations. If testing in a shared environment, mute these automations or expect test notifications.

## Database Additions (Component 9)

To avoid modifying the global `seed.sql` owned by Component 3, Component 9 includes its own isolated database scripts:

1. **`component_9_seed.sql`**: Adds three new simulated bookings (A, B, and C) specifically designed to test the itinerary workflows. Booking A has no package, Booking B has unconfirmed reservations, and Booking C is a clean run.
2. **`component_9_verify.sql`**: A read-only verification script. It does not change the schema. It simply runs `SELECT` queries to prove the workflows ran correctly (e.g., checking for duplicate days or orphaned itineraries).