# Workflow Documentation

> **Author:** Ani Ugwumsinachi · **Group:** 06 · **Component:** 9 of 12

Each section explains **purpose → input → logic → output → connections → errors**.

## Common configuration

All HTTP Request nodes use:

- **Credential:** `Supabase Service Role` (n8n **Custom Auth** credential). See
  `setup-and-configuration.md` for the exact contents. The credential lives in
  n8n; **never write a key into this file, a workflow export or the repository.**
- **Environment variable:** `SUPABASE_URL`, e.g. `https://<project-ref>.supabase.co`
  (no trailing slash).
- **Why the service-role (secret) key:** Component 9 creates records and must
  bypass Row Level Security. A publishable/anon key cannot write these tables.

## How the workflows are connected

Only **Workflow 1** is executed by hand. After filtering, it calls Workflows 2
to 5 in order with Execute Workflow nodes. Workflows 2 to 5 start with an
**Execute Workflow Trigger** (accept all data) and return their last node's
items to Workflow 1, which passes them to the next workflow.

---

## Workflow 1 — `01-get-confirmed-bookings.json`

| Node | Type | Purpose |
|---|---|---|
| Manual Trigger | Manual Trigger | Starts the whole run. |
| Fetch Confirmed Bookings | HTTP Request (GET) | Pulls confirmed bookings with nested customer, package/destination, reservations/suppliers and `itineraries(id)`. Query: `status=eq.Confirmed`, `select=…`, `order=id.asc`. |
| Flag Existing Itineraries | Code (JS) | Adds `already_has_itinerary` and `itinerary_id` to each booking. |
| Keep Bookings To Build | Code (JS) | Passes on only bookings without an itinerary. If none, nothing is returned and the run stops quietly here. |
| Run WF2 – Build Itinerary | Execute Workflow | Calls Workflow 2. |
| Run WF3 – Create Itinerary | Execute Workflow | Calls Workflow 3. |
| Run WF4 – Create Itinerary Days | Execute Workflow | Calls Workflow 4. |
| Run WF5 – Create Preparation Items | Execute Workflow | Calls Workflow 5 (set to *Always Output Data*). |
| Run Summary | Code (JS) | Reports `confirmed_bookings`, `bookings_sent_to_build`, `skipped_existing` and `preparation_items_inserted`. |

**Errors:** 401 if the credential is wrong; 400 if an embedded column name in
`select` is misspelled; "workflow not found" if a `REPLACE_WITH_WFn_ID`
placeholder was not replaced.

---

## Workflow 2 — `02-build-itinerary.json`

**Execute Workflow Trigger → Build Itinerary (Python)**

- **Input:** one item per booking from Workflow 1.
- **Node:** Code, language *Python (Native)*, mode *Run Once for All Items*.
  The code is `scripts/build_itinerary.py` (everything above its `CLI-BEGIN`
  marker) followed by `return run(_items)`.
- **Logic per booking:**
  1. Skip if `itineraries[]` is non-empty.
  2. Skip if `travel_start_date` is empty.
  3. `destination_id` = `packages.destinations.id` if present.
  4. `accommodation` = `packages.accommodation_details` (else `null`).
  5. `transport_information` from reservations whose supplier category is
     `Transport` or whose `service_required` contains "transfer" or "pickup".
  6. `tour_guide_supplier_id` / `tour_guide_details` from a reservation whose
     supplier category is `Tour Guide`.
  7. `days[]`: one row per date from start to end. Day 1 = Arrival, last day =
     Departure, others = "Day N" using `packages.included_activities`.
  8. `preparation_items[]`:
     - missing customer email or phone → `Other`;
     - non-empty `bookings.outstanding_information` → `Incomplete Travel Instructions`;
     - reservations in `Not Requested`, `Requested`, `Awaiting Confirmation`
       or `Rejected` → `Unconfirmed Reservation`.
- **Output:** one item per buildable booking (see the data contract below).
- **Errors:** a booking that cannot be built (no start date, already has an
  itinerary) is skipped. Any other Python exception fails the run. The runner
  needs `N8N_RUNNERS_STDLIB_ALLOW=datetime`.

---

## Workflow 3 — `03-create-itinerary.json`

**Execute Workflow Trigger → Prepare Itinerary Rows → Upsert Itinerary → Attach Days and Prep Items**

- **Prepare Itinerary Rows (Code):** keeps only the real `itineraries` columns
  (`booking_id, group_trip_id, destination_id, travel_start_date,
  travel_end_date, accommodation, transport_information,
  tour_guide_supplier_id, tour_guide_details, important_instructions,
  version`) in `__itineraryRows`, and keeps the full payloads in `__built`.
- **Upsert Itinerary (HTTP POST):** `/rest/v1/itineraries?on_conflict=booking_id`
  with `Prefer: resolution=merge-duplicates,return=representation`. An existing
  row for the same `booking_id` is updated and returned; new rows are inserted.
- **Attach Days and Prep Items (Code):** joins each saved row's `id` back to that
  booking's `days[]` and `preparation_items[]` by `booking_id`.
- **Output:** `{ id, booking_id, days[], preparation_items[] }` per booking.
- **Errors:** a unique violation other than `booking_id` means a real data
  problem and must fail the run. Do not set *Continue on Fail*.

---

## Workflow 4 — `04-create-itinerary-days.json`

**Execute Workflow Trigger → Map Days to Itinerary IDs → Insert Itinerary Days → Pass Items to WF5**

- **Map Days to Itinerary IDs (Code):** builds one row per day with
  `itinerary_id = id` (the id returned by Workflow 3) into `__dayRows`.
- **Insert Itinerary Days (HTTP POST):** `/rest/v1/itinerary_days` with
  `Prefer: resolution=ignore-duplicates,return=representation`; days that
  already exist are skipped. *Always Output Data* is on so the chain continues
  even when nothing new is inserted.
- **Pass Items to WF5 (Code):** returns the original trigger items so
  Workflow 5 still has `booking_id` and `preparation_items[]`.
- **Errors:** an FK violation on `itinerary_id` means Workflow 3 did not return an id.

---

## Workflow 5 — `05-create-preparation-items.json`

**Execute Workflow Trigger → Fetch Existing Preparation Items → Deduplicate Preparation Items → Insert Preparation Items**

- **Fetch Existing Preparation Items (HTTP GET):** `select=booking_id,item_type,description`
  filtered to `booking_id=in.(…)` for the bookings in this run. *Always Output Data* is on.
- **Deduplicate Preparation Items (Code):** builds a Set keyed by
  `booking_id||item_type||description`, reads the candidates from the trigger
  items' `preparation_items[]`, and puts only new ones into `__prepRows`.
- **Insert Preparation Items (HTTP POST):** `/rest/v1/preparation_items` with
  `Prefer: return=representation`.
- **Errors:** a CHECK violation if `item_type` is not one of the five allowed values.

---

## Cross-workflow data contract

| Field | Produced by | Used by |
|---|---|---|
| `booking_id` | Workflow 2 | 3, 4, 5 |
| `group_trip_id`, `destination_id` | Workflow 2 | 3 |
| `travel_start_date` / `travel_end_date` | Workflow 2 | 3 |
| `accommodation`, `transport_information` | Workflow 2 | 3 |
| `tour_guide_supplier_id` / `tour_guide_details` | Workflow 2 | 3 |
| `important_instructions`, `version` | Workflow 2 | 3 |
| `days[]` | Workflow 2 | 4 (via Workflow 3) |
| `preparation_items[]` | Workflow 2 | 5 (via Workflows 3 and 4) |
| `id` (itinerary id) | Workflow 3 (database) | 4 |
| `customer_email`, `customer_name`, `booking_ref` | Workflow 2 | not used by 3 to 5 (available for notifications) |