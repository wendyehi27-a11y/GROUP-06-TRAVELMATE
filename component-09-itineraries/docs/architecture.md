# Component 9 – Architecture

## 1. Purpose

Component 9 turns a **confirmed booking** into a **travel-ready itinerary**:

- One itinerary header per booking (`itineraries`).
- One row per travel day (`itinerary_days`).
- A list of outstanding preparation tasks (`preparation_items`).

It does not sell, price, reserve or pay. It consumes the output of
Components 6 (bookings), 7 (payments) and 8 (reservations) and produces the
artefacts the customer and operations team need before departure.

## 2. Position in TravelMate

Component 9 depends on:

| Upstream component | Data it provides |
|---|---|
| Component 3 (database) | All tables, triggers, RLS |
| Component 6 (bookings) | `bookings` rows with `status = 'Confirmed'` |
| Component 8 (suppliers/reservations) | `reservations` + `suppliers` attached to each booking |
| Component 10 (support) | Reads itineraries for itinerary-related tickets |

It feeds:

| Downstream component | Data it consumes from Component 9 |
|---|---|
| Component 11 (notifications) | Sends the itinerary to the customer |
| Component 12 (dashboards) | `v_dashboard_operations.incomplete_itineraries` |
| Component 10 | Ticket category "Itinerary Question" references an itinerary |

Component 9 **does not** modify other components' tables except to insert its
own three tables (`itineraries`, `itinerary_days`, `preparation_items`).

## 3. High-level architecture

```mermaid
flowchart LR
  A[Staff / n8n manual trigger] --> B[WF1: Get Confirmed Bookings]
  B -->|bookings with embeds| C[WF2: Build Itinerary - Python]
  C -->|itinerary rows + days + prep items| D[WF3: Upsert Itinerary]
  D -->|itinerary id per booking| E[WF4: Insert Itinerary Days]
  C -->|preparation items| F[WF5: Insert Preparation Items]
  D --> G[(Supabase: itineraries)]
  E --> H[(Supabase: itinerary_days)]
  F --> I[(Supabase: preparation_items)]
  B -.REST .-> G
  B -.REST .-> H
  B -.REST .-> I

  sequenceDiagram
  actor Ops as Operations staff
  participant WF1 as Workflow 1 (Fetch)
  participant DB as Supabase
  participant WF2 as Workflow 2 (Python)
  participant WF3 as Workflow 3 (Create itinerary)
  participant WF4 as Workflow 4 (Create days)
  participant WF5 as Workflow 5 (Prep items)

  Ops->>WF1: Manual trigger
  WF1->>DB: GET /bookings?status=eq.Confirmed&select=...,itineraries(id)
  DB-->>WF1: rows (with nested customers, packages, reservations, itineraries)
  WF1->>WF2: items (already_has_itinerary flag)
  WF2->>WF2: skip existing, build days[], prep[]
  WF2->>WF3: itinerary rows
  WF3->>DB: POST /itineraries (Prefer: resolution=merge-duplicates)
  DB-->>WF3: rows with id (existing or new)
  WF3->>WF4: itinerary rows + days[]
  WF4->>DB: POST /itinerary_days (Prefer: resolution=ignore-duplicates)
  WF2->>WF5: preparation items
  WF5->>DB: GET existing preparation_items
  WF5->>DB: POST new preparation_items (deduplicated)
  Ops-->>Ops: summary