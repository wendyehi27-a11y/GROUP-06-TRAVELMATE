# Component 9 – Architecture

> **Author:** Ani Ugwumsinachi · **Group:** 06 · **Component:** 9 of 12

## 1. Purpose

Component 9 turns a **confirmed booking** into a **travel-ready itinerary**:

- One itinerary header per booking (`itineraries`).
- One row per travel day (`itinerary_days`).
- A list of outstanding preparation tasks (`preparation_items`).

It does not sell, price, reserve or pay. It consumes the output of
Components 6 (bookings) and 8 (suppliers and reservations) and produces the
artefacts the customer and operations team need before departure.

## 2. Position in TravelMate

Component 9 depends on:

| Upstream component | Data it provides |
|---|---|
| Component 3 (database) | All tables, triggers, RLS |
| Component 6 (bookings) | `bookings` rows with `status = 'Confirmed'` |
| Component 8 (suppliers/reservations) | `reservations` + `suppliers` attached to each booking |

It feeds:

| Downstream component | Data it consumes from Component 9 |
|---|---|
| Component 10 (support) | Reads itineraries for itinerary-related tickets (category "Itinerary Question") |
| Component 11 (notifications) | Sends the itinerary to the customer |
| Component 12 (dashboards) | `v_dashboard_operations.incomplete_itineraries` |

Component 9 writes only to its own three tables (`itineraries`,
`itinerary_days`, `preparation_items`). The demo seed script also inserts
simulated rows into `bookings` and `reservations`; it is for testing only.

## 3. High-level architecture

Workflow 1 is the only entry point. It calls Workflows 2 to 5 in sequence
with Execute Workflow nodes; each workflow passes its output items to the next.

```mermaid
flowchart TD
  A[Manual Trigger] --> B[WF1: Get Confirmed Bookings]
  B -->|bookings without an itinerary| C[WF2: Build Itinerary - Python]
  C -->|itinerary payloads with days and prep items| D[WF3: Create Itinerary]
  D -->|saved itinerary id + days + prep items| E[WF4: Create Itinerary Days]
  E -->|same items| F[WF5: Create Preparation Items]
  F --> S[Run Summary]
  D --> G[(itineraries)]
  E --> H[(itinerary_days)]
  F --> I[(preparation_items)]
```

## 4. Sequence of a run

```mermaid
sequenceDiagram
  actor Ops as Operations staff
  participant WF1 as Workflow 1 (Fetch + orchestrate)
  participant DB as Supabase
  participant WF2 as Workflow 2 (Python)
  participant WF3 as Workflow 3 (Create itinerary)
  participant WF4 as Workflow 4 (Create days)
  participant WF5 as Workflow 5 (Prep items)

  Ops->>WF1: Execute
  WF1->>DB: GET /bookings?status=eq.Confirmed&select=...,itineraries(id)
  DB-->>WF1: bookings with nested customers, packages, reservations, itineraries
  WF1->>WF1: keep bookings with no itinerary
  WF1->>WF2: bookings to build
  WF2->>WF2: build itinerary fields, days[], preparation_items[]
  WF2-->>WF1: itinerary payloads
  WF1->>WF3: itinerary payloads
  WF3->>DB: POST /itineraries?on_conflict=booking_id (merge-duplicates)
  DB-->>WF3: saved rows with id
  WF3-->>WF1: id + booking_id + days[] + preparation_items[]
  WF1->>WF4: items from WF3
  WF4->>DB: POST /itinerary_days (ignore-duplicates)
  WF4-->>WF1: same items
  WF1->>WF5: items
  WF5->>DB: GET existing preparation_items for these bookings
  WF5->>DB: POST new preparation_items (deduplicated)
  WF1->>Ops: Run Summary
```

## 5. Design decisions

- **Idempotent by design.** WF1 skips bookings that already have an itinerary.
  `itineraries.booking_id` is UNIQUE, `itinerary_days` is UNIQUE on
  `(itinerary_id, day_number)`, and WF5 deduplicates preparation items in code
  because the schema has no unique constraint for them.
- **Ids are never guessed.** Days and preparation items are attached to the
  itinerary `id` that Supabase returns from WF3.
- **One canonical builder.** `scripts/build_itinerary.py` is embedded verbatim
  in WF2; `scripts/validate_setup.py` checks that they still match.
- **Credentials stay in n8n.** No key appears in a workflow export or in the repository.
