
---

```markdown
# Workflow Documentation

> **Author:** <Ani Ugwumsinachi Nicole> · **Group:** 06 · **Component:** 9 of 12

Each section explains **purpose → input → logic → output → connections → errors**.

All HTTP nodes use:
- **Header credential**: `n8n-nodes-base.httpHeaderAuth`
  - `apikey` = `<sb_publishable_ewvN9kDjHAA1_Ks8DafhJw_nMGoC0WU>`
  - `Authorization` = `Bearer <sb_publishable_ewvN9kDjHAA1_Ks8DafhJw_nMGoC0WU>`
- **Environment variable**: `SUPABASE_URL` (e.g. `https://jogwjyawbghnyotpjvhy.supabase.co`)
- **Note:** The `service_role` key is required because Component 9 creates records (itineraries, days, preparation items) and bypasses Row Level Security (RLS). The `anon` key will fail with a 401 Unauthorized error.

---

## Workflow 1 — `01-get-confirmed-bookings.json`

### Nodes

**Manual Trigger**
- Purpose: start the run by hand from the n8n editor.
- Input / output: emits one empty item.
- Connects to: `Fetch Confirmed Bookings`.

**Fetch Confirmed Bookings** (HTTP Request)
- Purpose: pull the candidate bookings with everything they need.
- Query: `status=eq.Confirmed`, `select=...customers(...),packages(...destinations(...)),reservations(...suppliers(...)),itineraries(id)`, `order=id.asc`.
- Processing: PostgREST returns one JSON object per booking, with nested arrays.
- Output: array of booking objects, each with `itineraries: []` or `itineraries: [{id}]`.
- Connects to: `Flag Existing Itineraries`.
- Errors: 401 if the service-role key is wrong; 400 if any embedded column name is misspelled (checked in `testing-and-troubleshooting.md`).

**Flag Existing Itineraries** (Code)
- Purpose: add `already_has_itinerary` and `itinerary_id` to each item.
- Logic: `Array.isArray(b.itineraries) && b.itineraries.length > 0`.
- Output: same items, plus two extra fields.

**Split Build / Skip** (Code)
- Purpose: separate the summary item from the items that still need an itinerary.
- Output: first item `{kind:'summary', total, to_build, skipped:[booking_refs]}`; remaining items are the bookings to build.

---

## Workflow 2 — `02-build-itinerary.json`

### Nodes

**Manual Trigger** — see Workflow 1.

**Fetch Confirmed Bookings** — identical query to Workflow 1, kept here so the workflow can run independently.

**Build Itinerary (Python)** — Code node, `language: python`, `mode: runOnceForAllItems`.

- Purpose: derive `itineraries` fields, `days[]`, and `preparation_items[]` for each booking that does not have one.
- Logic:
  1. Skip any item with a non-empty `itineraries[]`.
  2. `travel_start_date` from `bookings.travel_start_date`. If empty → skip (logged in the returned item count).
  3. `destination_id` = `packages.destinations.id` if present.
  4. `accommodation` = `packages.accommodation_details` (fallback: `None`).
  5. `transport_information` is built from reservations whose supplier category is `Transport` or whose `service_required` contains "transfer"/"pickup".
  6. `tour_guide_supplier_id` and `tour_guide_details` from a reservation whose supplier category is `Tour Guide`.
  7. `days[]`: one row per day between start and end. Day 1 = Arrival, last = Departure, others = "Day N" with `packages.included_activities` as the activity text.
  8. `preparation_items[]`:
     - Missing customer email/phone → `Other`.
     - Non-empty `bookings.outstanding_information` → `Incomplete Travel Instructions`.
     - Reservations in `Not Requested | Requested | Awaiting Confirmation | Rejected` → `Unconfirmed Reservation`.
- Output per item: fields for `itineraries`, plus `days`, `preparation_items`, `customer_email`, `customer_name`. The canonical source is `scripts/build_itinerary.py`; its `run(items)` function is what the node executes. The Code node payload is that file followed by the three-line n8n entry point (`out = run(items)` / `return out`) documented at the bottom of the script. Only `datetime`, `json`, `sys`, `argparse`, `re` are imported; all are available in n8n's native Python runner.
- Connects to: Workflow 3 (itinerary rows) and Workflow 5 (preparation items).
- Error handling: any Python exception fails the run. The script is wrapped so a single malformed booking does not abort the rest (each `continue` skips just that booking).

---

## Workflow 3 — `03-create-itinerary.json`

**Manual Trigger** → **Upsert Itinerary** (HTTP Request)

- URL: `{{$env.SUPABASE_URL}}/rest/v1/itineraries`.
- Header: `Prefer: resolution=merge-duplicates,return=representation`.
- Body: the array in `__itineraryRows`.
- Purpose: insert the itinerary; on conflict of `booking_id` (the UNIQUE column) return the existing row.
- Output: every booking's itinerary row, **with `id`**, and any extra fields sent back (including the caller's `days[]` if `__itineraryRows` includes them — Workflow 4 reads `days[]` from these items directly).
- Connects to: Workflow 4.
- Errors: unique conflict outside `booking_id` fails the run (intended — a real data issue). Never set *Continue on fail*.

---

## Workflow 4 — `04-create-itinerary-days.json`

**Manual Trigger** → **Map Days to Itinerary IDs** (Code) → **Insert Itinerary Days** (HTTP)

**Map Days to Itinerary IDs**
- Purpose: turn `(itinerary_id, day_number, day_date, title, activities, accommodation, transport_notes)` rows.
- Uses `it.json.id` (returned by Workflow 3) — not a guessed value.
- Skips an item with no `days[]`.

**Insert Itinerary Days**
- URL: `{{$env.SUPABASE_URL}}/rest/v1/itinerary_days`.
- Header: `Prefer: resolution=ignore-duplicates,return=representation`.
- Body: `__dayRows` array.
- Output: rows for days that were actually inserted.
- Errors: FK violation on `itinerary_id` means Workflow 3 did not return an id — an invariant failure and must fail the run.

---

## Workflow 5 — `05-create-preparation-items.json`

**Manual Trigger** → **Fetch Existing Preparation Items** → **Deduplicate Preparation Items** → **Insert Preparation Items**

**Fetch Existing Preparation Items**
- Purpose: pull `(booking_id, item_type, description)` for every existing row.
- URL: `{{$env.SUPABASE_URL}}/rest/v1/preparation_items?select=booking_id,item_type,description`.

**Deduplicate Preparation Items**
- Builds a `Set` keyed by `booking_id||item_type||description`.
- For each incoming item with `__prepCandidates`, skip any candidate already in the set; add the rest to `__prepRows`.
- Output: `{__prepRows, count}`.

**Insert Preparation Items**
- URL: `{{$env.SUPABASE_URL}}/rest/v1/preparation_items`.
- Header: `Prefer: return=representation`.
- Body: `__prepRows`.
- Errors: CHECK violation if `item_type` is not one of the five allowed values — fails the run loudly.

---

## Cross-workflow data contract

Between Workflow 2 and 3–5:

| Field | Source | Used by |
|---|---|---|
| `booking_id` | Workflow 2 | 3, 4, 5 |
| `group_trip_id` | Workflow 2 | 3 |
| `destination_id` | Workflow 2 | 3 |
| `travel_start_date` / `_end_date` | Workflow 2 | 3, 4 |
| `accommodation` | Workflow 2 | 3, 4 |
| `transport_information` | Workflow 2 | 3 |
| `tour_guide_supplier_id` / `_details` | Workflow 2 | 3 |
| `important_instructions` | Workflow 2 | 3 |
| `version` | Workflow 2 | 3 |
| `days[]` | Workflow 2 | 4 |
| `preparation_items[]` | Workflow 2 | 5 (renamed to `__prepCandidates`) |
| `customer_email`, `customer_name` | Workflow 2 | downstream notifications (not consumed in 3–5) |