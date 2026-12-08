# TravelMate — Component 9: Travel Itinerary Management

Automated itinerary generation for confirmed TravelMate bookings. Component 9 uses **n8n, Python and Supabase** to generate an itinerary, its daily travel plan, and a checklist of outstanding preparation tasks.

| Project information | Details |
|---|---|
| Course | Group 06 Capstone |
| Project | TravelMate |
| Component | 9 of 12 |
| Component name | Travel Itinerary Management |
| Component owner | Ani Ugwumsinachi |

---

## Table of Contents

1. [Overview](#overview)
2. [Key Features](#key-features)
3. [Architecture Overview](#architecture-overview)
4. [Technologies Used](#technologies-used)
5. [Project Structure](#project-structure)
6. [Prerequisites](#prerequisites)
7. [Environment Configuration](#environment-configuration)
8. [Supabase Configuration](#supabase-configuration)
9. [Importing the n8n Workflows](#importing-the-n8n-workflows)
10. [Python Task Runner](#python-task-runner)
11. [Running the Workflows](#running-the-workflows)
12. [Testing and Verification](#testing-and-verification)
13. [Expected Outputs](#expected-outputs)
14. [Troubleshooting](#troubleshooting)
15. [Security Considerations](#security-considerations)
16. [Future Improvements](#future-improvements)

---

## 1. Overview

Component 9 is responsible for generating and managing travel itineraries for confirmed bookings.

For each eligible booking, the component creates:

1. **Itinerary:** One itinerary record per booking. The `booking_id` is unique.
2. **Itinerary Days:** A daily travel plan, with Day 1 representing arrival and the final day representing departure.
3. **Preparation Items:** A checklist of outstanding documents, unconfirmed reservations and incomplete travel instructions.

The component consumes booking and reservation information produced by other TravelMate components and organizes it into a structured itinerary.

It does not handle payments, bookings, pricing or reservations.

## 2. Key Features

- **Automated itinerary generation:** Creates itinerary records and associated travel information.
- **Duplicate prevention:** Uses database uniqueness constraints and PostgREST preferences to prevent duplicate itinerary and day records during repeated executions.
- **Missing relationship handling:** Supports bookings without an associated package, destination or reservation.
- **Transport and guide information:** Derives relevant information from reservations and supplier records.
- **Preparation checklist:** Tracks outstanding requirements using the supported item types:
  - Missing Registration Information
  - Outstanding Documents
  - Unconfirmed Reservation
  - Incomplete Travel Instructions
  - Other
- **Secure credential handling:** Keeps Supabase service-role credentials in n8n's credential store rather than embedding them in workflow code.
- **Database verification:** Includes SQL scripts for generating simulated test data and checking workflow results.

## 3. Architecture Overview

The component uses a sequence of n8n workflows to retrieve bookings, process itinerary information and save the results to Supabase.

```text                       
            Manual Trigger
                   |
                   v
        WF1: Fetch Confirmed Bookings
                   |
                   v
        WF2: Build Itinerary (Python)
                   |
                   v
        WF3: Create Itinerary ---------> itineraries
                   |
                   v
        WF4: Create Itinerary Days ----> itinerary_days
                   |
                   v
        WF5: Create Preparation Items -> preparation_items
```
WF1 triggers WF2 to WF5 using WF5 using Execute Workflow nodes
The detailed architecture and workflow sequence are documented in [`docs/architecture.md`](docs/architecture.md).

## 4. Technologies Used

| Technology | Purpose |
|---|---|
| n8n | Workflow automation and orchestration |
| Supabase | PostgreSQL database and REST API |
| Python | Itinerary and preparation-item generation |
| Docker | Running n8n and its external task runner |
| PostgREST | Database operations through HTTP requests |

The Python implementation uses the standard library and does not require third-party Python packages.

## 5. Project Structure

The component is organized into database scripts, documentation, Python scripts and n8n workflow exports.

```text
component-09-itineraries/
│
├── README.md
├── CHANGELOG.md
├── .gitignore
│
├── database/
│   ├── component_9_seed.sql
│   └── component_9_verify.sql
│
├── docs/
│   ├── architecture.md
│   ├── database-documentation.md
│   ├── setup-and-configuration.md
│   ├── testing-and-troubleshooting.md
│   └── workflow-documentation.md
│
├── scripts/
│   ├── build_itinerary.py
│   └── validate_setup.py
│
└── workflows/
    ├── 01-get-confirmed-bookings.json
    ├── 02-build-itinerary.json
    ├── 03-create-itinerary.json
    ├── 04-create-itinerary-days.json
    └── 05-create-preparation-items.json
```

## 6. Prerequisites

Before setting up Component 9, ensure that you have:

- A configured TravelMate Supabase project with the shared database schema and seed data already applied.
- Access to the relevant booking, reservation and supplier tables.
- - n8n version that supports the Python (Native) Code node and external task runners (tested on v`2.40.7`).
- Docker Desktop or another Docker host.
- An n8n deployment configured to use the external Python task runner.
- Access to the Supabase project URL and service-role key.

**Note:** Component 9 provides its own additional seed and verification scripts. These are located in the `database/` directory.

## 7. Environment Configuration

Configure the required environment variables in the Docker Compose configuration used by your n8n deployment.

| Variable | Required | Purpose |
|---|---|---|
| `SUPABASE_URL` | Yes | Supabase project URL used by the HTTP Request nodes |
| `N8N_RUNNERS_ENABLED` | Yes | Enables task runners |
| `N8N_RUNNERS_MODE` | Yes | Sets the runner mode to `external` |
| `N8N_RUNNERS_AUTH_TOKEN` | Yes | Authenticates communication with the external runner |
| `GENERIC_TIMEZONE` | Recommended | Sets the workflow timezone, e.g. `Africa/Lagos` |
| `N8N_RUNNERS_STDLIB_ALLOW` | Yes (runner service) | Allows the Python standard-library modules used by WF2, e.g. `datetime` |

Ensure that `N8N_RUNNERS_AUTH_TOKEN` has the same value in the n8n and runner service configurations.

Do not commit actual credentials or secret values to the repository.

## 8. Supabase Configuration

### Step 1: Obtain your Supabase project URL

1. Open Supabase Studio.
2. Navigate to **Project Settings → API**.
3. Copy the Project URL.
4. Configure it as `SUPABASE_URL` in your n8n environment.

### Step 2: Configure the service-role credential

In n8n:

1. Navigate to **Credentials**.
2. Select **New Credential**.
3. Choose **Header Auth**.
4. Create a credential named `Supabase Service Role`.
5. Configure the required authorization headers:

| Header | Value |
|---|---|
| `Authorization` | `Bearer <service_role_key>` |
| `apikey` | `<service_role_key>` |

Replace the placeholders with the actual service-role key.

**Security:** Never place the service-role key in a committed file, workflow export or public repository.

## 9. Importing the n8n Workflows

The component contains five exported n8n workflows.

To import them:

1. Open your n8n instance.
2. Navigate to **Workflows**.
3. Select **Import from File**.
4. Import WF2 to WF5 first, then WF1. Note each workflow's ID from its URL and enter them in the four "Run WF…" Execute Workflow nodes in WF1.
5. Open each HTTP Request node and select the `Supabase Service Role` credential.
6. Confirm that the Supabase URL references `{{$env.SUPABASE_URL}}`.
7. Save each workflow.

Import all five workflows before running the component.

## 10. Python Task Runner

Component 9 uses Python for itinerary generation.

The main implementation is:

`scripts/build_itinerary.py`

The Python Code node in `02-build-itinerary.json` uses the same itinerary-building logic.

The external Python task runner must be enabled in the Docker Compose configuration:

```yaml
N8N_RUNNERS_ENABLED: "true"
N8N_RUNNERS_MODE: "external"
```

The runner authentication token must also be configured consistently in both services.

No additional Python packages are required.

## 11. Running the Workflows

Execute **WF1 – Get Confirmed Bookings** only. It retrieves confirmed bookings without an itinerary and calls the remaining workflows in order:

| Step | Workflow | Responsibility |
|---|---|---|
| 1 | WF1 – Get Confirmed Bookings | Retrieves bookings and starts the chain |
| 2 | WF2 – Build Itinerary | Builds itinerary, days and preparation items (Python) |
| 3 | WF3 – Create Itinerary | Upserts the itinerary and returns its id |
| 4 | WF4 – Create Itinerary Days | Inserts the daily plan |
| 5 | WF5 – Create Preparation Items | Inserts new preparation items |

WF2 to WF5 are called by WF1 and are not run on their own. The final "Run Summary" node reports the totals.
## 12. Testing and Verification

Component 9 includes two SQL scripts:

| File | Purpose |
|---|---|
| `component_9_seed.sql` | Creates simulated test data |
| `component_9_verify.sql` | Checks the results of itinerary generation |

### Testing procedure

1. Open Supabase Studio.
2. Review and execute `database/component_9_seed.sql`.
3. Execute `database/component_9_verify.sql` before running the workflows.
4. Record the initial `to_build` count.
5. Run workflows WF1 through WF5 in sequence.
6. Execute the verification script again.

After a successful run, the number of bookings remaining to be processed should decrease. Orphan and duplicate checks should return zero.

For detailed test cases, see [`docs/testing-and-troubleshooting.md`](docs/testing-and-troubleshooting.md).

## 13. Expected Outputs

After a successful run using the three simulated bookings provided by the component seed script, the expected results are:

| Booking | Itineraries | Days | Preparation Items |
|---|---:|---:|---:|
| A – No package | 1 | 4 | 1 |
| B – Cape Town | 1 | 7 | 3 |
| C – Zanzibar | 1 | 6 | 1 |
| **Total** | **3** | **17** | **5** |

These figures represent the expected results for the supplied simulated test data.

## 14. Troubleshooting

| Issue | Possible solution |
|---|---|
| `401 Unauthorized` | Confirm that both `Authorization` and `apikey` headers are configured correctly. |
| `409 duplicate key` on `/itineraries` | Check the `resolution=merge-duplicates` preference header and that the URL includes `?on_conflict=booking_id`. |
| `409 duplicate key` on `/itinerary_days` | Check the `resolution=ignore-duplicates` preference header. |
| Workflow 3 returns no `id` | Confirm that `return=representation` is included in the `Prefer` header. |
| Python node reports `_items` or `items` is not defined | Confirm the Code node language is Python (Native), mode is Run Once for All Items, and the code uses `_items`. |
| Python node reports a blocked import | Add `N8N_RUNNERS_STDLIB_ALLOW: "datetime"` to the runner service. |
| Python runner connection fails | Check the external runner configuration and matching authentication tokens. |

For additional troubleshooting information, see [`docs/testing-and-troubleshooting.md`](docs/testing-and-troubleshooting.md).

## 15. Security Considerations

- Supabase service-role credentials must remain in n8n's credential store.
- Never commit `.env` files or actual authentication tokens.
- Keep sensitive configuration out of workflow exports.
- Use simulated data for component testing.
- Review database permissions and Row Level Security policies as part of the shared TravelMate database configuration.

## 16. Future Improvements

Potential improvements to Component 9 include:

- Creating an Execute Workflow chain to run WF1 through WF5 automatically.
- Introducing a Supabase database webhook to trigger itinerary generation when a booking becomes confirmed.
- Adding a preparation-item update workflow to mark tasks as resolved when outstanding requirements are completed.
- Introducing additional uniqueness constraints for preparation items to strengthen duplicate prevention.

---

**TravelMate – Group 06 Capstone Project**

Component 9: Travel Itinerary Management