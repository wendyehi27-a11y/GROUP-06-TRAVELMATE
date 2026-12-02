# TravelMate — Component 9: Travel Itinerary Management

Automated itinerary generation for confirmed TravelMate bookings. Given a
confirmed booking, Component 9 creates a single itinerary record, its daily
plan, and a checklist of outstanding preparation tasks — all via n8n and
Supabase.

- **Course:** Group 06 capstone
- **Group:** 06 — TravelMate
- **Component:** 9 of 12 — Travel Itinerary Management
- **Component owner:** <Ani Ugwumsinachi>

---

## Table of contents

1. [Overview](#overview)
2. [Key features](#key-features)
3. [Architecture overview](#architecture-overview)
4. [Tools and technologies](#tools-and-technologies)
5. [Folder structure](#folder-structure)
6. [Prerequisites](#prerequisites)
7. [Installation and setup](#installation-and-setup)
8. [Supabase configuration](#supabase-configuration)
9. [n8n workflow import](#n8n-workflow-import)
10. [Python task runner](#python-task-runner)
11. [Environment variables](#environment-variables)
12. [How to run](#how-to-run)
13. [How to test](#how-to-test)
14. [Verification](#verification)
15. [Expected outputs](#expected-outputs)
16. [Troubleshooting](#troubleshooting)
17. [Security considerations](#security-considerations)
18. [Future improvements](#future-improvements)

---

## Overview

Component 9 listens for confirmed bookings and, for each one, builds:

1. **Itinerary** — one row per booking (`itineraries.booking_id` is UNIQUE).
2. **Days** — one row per travel day (`itinerary_days`), day 1 = Arrival,
   last day = Departure.
3. **Preparation items** — outstanding documents, unconfirmed reservations,
   incomplete travel instructions (`preparation_items`).

It does not sell, price, reserve, or pay. It consumes the output of
Components 6 (bookings), 7 (payments) and 8 (reservations) and produces the
artefacts the customer and operations team need before departure.

## Key features

- **Idempotent** — re-running the same confirmed bookings produces no
  duplicates. Uses the UNIQUE constraint on `itineraries.booking_id` via
  PostgREST `merge-duplicates`, and `ignore-duplicates` on `itinerary_days`.
- **Handles missing relations** — bookings without a package, destination,
  or reservations still get a valid itinerary.
- **Derives transport and guide info** from `reservations` + `suppliers`.
- **Preparation checklist** with the exact `item_type` values enforced by
  the schema: `Missing Registration Information`, `Outstanding Documents`,
  `Unconfirmed Reservation`, `Incomplete Travel Instructions`, `Other`.
- **No secrets in code** — every HTTP node reads `$env.SUPABASE_URL` and a
  header-auth credential held only in n8n.
- **Safe seed data** — `database/component_9_seed.sql` is simulated-only
  and safe to re-run (sentinel-guarded).
- **Read-only verification** — `database/component_9_verify.sql` proves the
  workflows worked (orphans, coverage, duplicates, day-count).

## Architecture overview
 ```text
  Manual trigger
     │
     ▼
  WF1 Fetch confirmed bookings ──► WF2 Build itinerary (Python)
                                     │
                          ┌──────────┼─────────────┐
                          ▼          ▼             ▼
                     WF3 Upsert   WF4 Insert   WF5 Insert
                     itinerary    days         prep items
                          │          │             │
                          ▼          ▼             ▼
                   itineraries  itinerary_days  preparation_items
  ```

  Full architecture and sequence diagrams live in
  [`docs/architecture.md`](docs/architecture.md). GitHub renders the Mermaid
  blocks automatically on that page.

  ## Tools and technologies

| Tool | Purpose |
|---|---|
| n8n | Workflow orchestration, HTTP to Supabase, Python Code node |
| Supabase | PostgreSQL + PostgREST (REST API) + Auth |
| Python (native n8n runner) | Itinerary and prep-item generation — stdlib only |
| Docker | Local n8n + runner containers |
| PostgREST `Prefer` headers | Idempotent upsert / ignore-duplicates |

## Folder structure

```text
component-9-travel-itinerary-management/
├── .env.example
├── .gitignore
├── CHANGELOG.md
├── LICENSE
├── README.md
├── workflows/
│   ├── 01-get-confirmed-bookings.json
│   ├── 02-build-itinerary.json
│   ├── 03-create-itinerary.json
│   ├── 04-create-itinerary-days.json
│   └── 05-create-preparation-items.json
├── scripts/
│   ├── build_itinerary.py
│   └── validate_setup.py
├── database/
│   ├── component_9_seed.sql
│   └── component_9_verify.sql
└── docs/
    ├── architecture.md
    ├── workflow-documentation.md
    ├── database-documentation.md
    ├── setup-and-configuration.md
    └── testing-and-troubleshooting.md

## Prerequisites

Before you begin, ensure you have the following ready:

- **A Supabase project** with `schema.sql` and `seed.sql` already applied.
  *(Optionally, review and run `database/component_9_seed.sql` and `database/component_9_verify.sql` to test).*
- **n8n v1.60+** with the Python task runner enabled.
- **Docker Desktop** (or a Docker host) installed on your machine for n8n.
- **Python 3.10+** (this is bundled in the n8n runner image, so you don't need it on your host machine).
- **No third-party Python packages** are required. The scripts only use the standard library (`datetime`, `json`, `sys`, `argparse`, `re`, `pathlib`).

## Installation and setup

Follow these steps to get your environment running locally:

### 1. Configure Environment Variables
Copy the template file and fill in your actual Supabase values:
```bash
cp .env.example .env
# Open .env and set your SUPABASE_URL and N8N_RUNNERS_AUTH_TOKEN

## Supabase configuration

1. In Supabase Studio, go to **Project settings** → **API**.
2. Copy the following values:
   - **Project URL**: Set this as the `SUPABASE_URL` environment variable.
   - **service_role key**: Keep this **secret**. It is used only in n8n's header credential.
3. In n8n, go to **Credentials** → **New** → **Header Auth**:
   - Name: `Supabase Service Role`
   - Header name: `Authorization`
   - Header value: `Bearer <service_role_key>`
   - Add a second header: `apikey` = `<service_role_key>`
4. **Never** place the service-role key in `.env` or any committed file.

## n8n workflow import

For each file under the `workflows/` folder:
1. In n8n, click **Workflows** → **Import from File**.
2. Select the JSON file (e.g., `01-get-confirmed-bookings.json`).
3. Open every **HTTP Request** node and select the `Supabase Service Role` credential.
4. Confirm the URL shows `{{$env.SUPABASE_URL}}` (not a literal URL).
5. Save the workflow.

## Python task runner

The runner is enabled by setting `N8N_RUNNERS_ENABLED=true` and `N8N_RUNNERS_MODE=external` in your `docker-compose.yml` file.

The canonical Python implementation is [`scripts/build_itinerary.py`](scripts/build_itinerary.py). The Code node in `02-build-itinerary.json` uses this exact script.

## Environment variables

| Variable | Required | Purpose |
|---|---|---|
| `SUPABASE_URL` | Yes | Base URL used by every HTTP node |
| `N8N_RUNNERS_ENABLED` | Yes | Enables the Python Code node |
| `N8N_RUNNERS_AUTH_TOKEN` | Yes | Authenticates the runner (must be the same value in both services) |
| `GENERIC_TIMEZONE` | Recommended | `Africa/Lagos` |

## How to run

1. Run `database/component_9_seed.sql` in Supabase Studio (after reviewing it).
2. In n8n, execute the workflows in this order:
   ```text
   WF1 (inspect summary)
   WF2 → WF3 → WF4
        → WF5

After the run, inspect Supabase using this SQL query:
    select i.id, i.booking_id,
       (select count(*) from itinerary_days d where d.itinerary_id = i.id) as days,
       (select count(*) from preparation_items p where p.booking_id = i.booking_id) as prep
  from itineraries i order by i.id desc;


### 13. How to test
```markdown
## How to test

[`docs/testing-and-troubleshooting.md`](docs/testing-and-troubleshooting.md) contains eight explicit test cases (TC-01 to TC-08). These cover new bookings, missing packages, unconfirmed reservations, and duplicate prevention.

## Verification

> **Note on Database Changes:** Component 9 does not alter the core database schema. Instead, it adds two new, safe SQL scripts: a seed file to generate test data (`database/component_9_seed.sql`) and a read-only verification file (`database/component_9_verify.sql`).

Run `database/component_9_verify.sql` in Supabase Studio:
1. **Before** running the workflows, record the `to_build` count.
2. Run Workflows 2 → 3 → 4 → 5.
3. **After** the workflows, re-run the script. The `to_build` count should decrease. All orphan and duplicate counts must be 0.


## Expected outputs

After a clean run over the three demo bookings created by `component_9_seed.sql`:

| Booking | Itineraries | Days | Prep items |
|---|---|---|---|
| A (no package) | 1 | 4 | 1 |
| B (Cape Town, 2 reservations) | 1 | 7 | 3 |
| C (Zanzibar, clean) | 1 | 6 | 1 |
| **Total** | **3** | **17** | **5** |

## Troubleshooting

| Error | Fix |
|---|---|
| `401 Unauthorized` | Header credential missing `apikey` or `Authorization`; re-add both |
| `409 duplicate key` on `/itineraries` | `Prefer: resolution=merge-duplicates` header not applied |
| `409 duplicate key` on `/itinerary_days` | `Prefer: resolution=ignore-duplicates` not applied |
| Workflow 3 returns no `id` | `return=representation` missing from the `Prefer` header |
| Python node: `items is not defined` | Language must be Python (Native), Mode = Run Once for All Items |

## Security considerations

- **Service-role key** lives only in n8n's credential store. Never in the repo.
- **No secrets committed** — `.env` is gitignored.
- **RLS** protects all three target tables.
- **Seed scripts are simulated-data only** and idempotent.

## Future improvements

- Add an **Execute Workflow** chain so WF1 → WF5 runs in one click.
- Add a **Supabase database webhook** → n8n trigger on `bookings.status = 'Confirmed'` so itineraries are generated automatically.
- Add a **preparation items UPDATE workflow** that marks items resolved when a reservation is confirmed.
- Add **row-level uniqueness** on `preparation_items` as a schema migration.
