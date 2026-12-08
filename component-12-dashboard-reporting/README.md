# Component 12 — TravelMate Staff Dashboard and Reporting

- **Component:** 12 — Administrative Dashboard and Reporting System
- **Owner:** Omofolawe Isaac
- **Live dashboard:** [Open the TravelMate staff sign-in page](https://travelmatestaffdashboardbygroup06.netlify.app/)
- **Database:** Component 3 shared Supabase project
- **Status:** Public dashboard deployed; payment actions use Component 7 workflows through a protected Netlify Function
- **Access model:** Supabase Auth + the shared database's Row Level Security (RLS)

Component 12 gives authorized TravelMate staff one place to review enquiries, bookings, payment records, supplier reservations, trip readiness, customer activity and reports. Payment recording, verification, editing and refunds go through Component 7 workflows; C12 does not write payment entries directly to Supabase.

> The dashboard code does not contain a staff password or Supabase service-role key. The public URL exposes the sign-in page; access to records depends on Supabase Auth and the project's RLS policies.

---

## Contents

1. [What the dashboard covers](#1-what-the-dashboard-covers)
2. [How it works](#2-how-it-works)
3. [Pages and data sources](#3-pages-and-data-sources)
4. [Reports and exports](#4-reports-and-exports)
5. [Run it locally](#5-run-it-locally)
6. [Staff sign-in and permissions](#6-staff-sign-in-and-permissions)
7. [Payment integration setup](#7-payment-integration-setup)
8. [Data boundaries and known gaps](#8-data-boundaries-and-known-gaps)
9. [Files](#9-files)
10. [Troubleshooting](#10-troubleshooting)

---

## 1. What the dashboard covers

| Dashboard area | What staff can review |
|---|---|
| Overview | Enquiry and booking totals, upcoming trips, customer counts, itinerary gaps, outstanding requirements and reservations waiting for a supplier |
| Enquiries | Recent enquiry records and follow-ups due |
| Bookings | Booking references, customers, packages, travel dates, traveller counts, amounts and status |
| Payment records | Payment list, booking payment history, verify queue, bookings not ready, record, verify, edit and refund actions |
| Suppliers and reservations | Active supplier totals and reservation confirmation status |
| Travel operations | Upcoming trips, incomplete itineraries and bookings that still need information, payment or supplier confirmation |
| Customers | Customer records stored in the shared database |
| Communications | Workflow messages recorded in `communication_log` |
| Reports | Eight report views with CSV download |

The interface formats money as NGN and dates in the Africa/Lagos time zone.

## 2. How it works

```mermaid
flowchart LR
  Staff[TravelMate staff] -->|email and password| Auth[Supabase Auth]
  Browser[Component 12 dashboard] -->|publishable key| Auth
  Browser -->|authenticated read requests| RLS[Supabase RLS policies]
  RLS --> DB[(Component 3 shared database)]
  DB --> Views[Dashboard and reporting views]
  Views --> Browser
  Browser -->|signed-in staff session| Function[Netlify payment function]
  Function -->|active staff check and server key| C7[Component 7 n8n workflows]
  C7 --> Function
  Function --> Browser
```

1. A staff member signs in with a Supabase Auth account.
2. The browser uses the Supabase project URL and publishable key to create an authenticated session.
3. Dashboard queries use that session and the permissions granted by Supabase RLS.
4. Read-only pages display database views and records.
5. Payment actions go through the Netlify Function, which validates the Supabase session and active staff record before forwarding the request to C7. The C7 API key stays in Netlify's server environment.

The publishable key is intended for browser use. It does not grant admin access by itself. Never replace it with a service-role key.

**Current schema security caveat:** Component 3's checked-in `schema.sql` section 17 creates a `FOR ALL` policy for the `authenticated` role on every table and grants that role all table privileges. The same section says this should be replaced with a staff-table check before going live. The payment page now has write actions through the C7 server proxy, while the rest of the dashboard remains read-only. The database policy is broader than this UI: any authenticated account may have full table access under that schema. Component 3 should restrict access to active staff and grant only the operations each component needs before treating this as production-safe. Confirm the deployed project's actual policies with the database owner.

## 3. Pages and data sources

The dashboard uses the Component 3 schema and views documented in [`component-03-central-database/README.md`](../component-03-central-database/README.md).

| Page / feature | Database objects read |
|---|---|
| Overview metrics | `v_dashboard_enquiries`, `v_dashboard_bookings`, `v_dashboard_suppliers`, `v_dashboard_operations`, `v_dashboard_customers` |
| Enquiry follow-up | `v_enquiries_needing_followup`, `enquiries`, related `customers` |
| Bookings not ready | `v_bookings_not_ready`, `bookings`, related `customers` and `packages` |
| Upcoming trips | `v_upcoming_trips` |
| Travel operations | `v_dashboard_operations`, `v_bookings_not_ready`, `v_upcoming_trips`, `itineraries` with `itinerary_days`, unresolved `preparation_items`, `v_reservations_awaiting_confirmation` |
| Payment summary report | `v_booking_payment_summary` |
| Payments page | Component 7 payment list, booking payments, unverified payments, bookings not ready and payment action endpoints |
| Supplier reservations | `v_reservations_awaiting_confirmation`, `reservations`, `suppliers` |
| Customer activity | `customers`, related `communication_log` |
| Communications | `communication_log` |
| Catalogue reports | `destinations`, `packages`, related `bookings` |

The views are defined in Component 3's `schema.sql`. They centralize counts and operational rules so the dashboard does not invent its own status calculations.

### Component 9 itinerary and preparation data

The Operations page follows Component 9's shared data contract. The dashboard reads the `incomplete_itineraries` count from `v_dashboard_operations`, then lists the eligible bookings and checks their related itinerary days to show whether each has no itinerary header or an itinerary with no daily records. An itinerary counts as complete for this coverage check when it has at least one associated `itinerary_days` row. Eligible bookings have status `Pending`, `Confirmed` or `Awaiting Information` and a travel start date of today or later (Africa/Lagos date). The `itineraries` table has no status column.

The page also lists unresolved rows from `preparation_items`, including their allowed item type, description and booking reference. Itinerary and preparation records are displayed from the shared database; C12 does not create or update them. Read access to these tables and their related booking/customer records must be allowed by Supabase RLS. The existing Component 9 seed scenarios describe workflow inputs and are not treated as proof that generated itinerary records exist.

## 4. Reports and exports

The Reports page provides these CSV-exportable reports:

1. Travel enquiries
2. Bookings
3. Destinations
4. Travel packages
5. Supplier reservations
6. Customer activity
7. Travel operations
8. Payment record summary

CSV files are generated in the browser from the rows loaded for the selected report. The dashboard does not write exported files back to Supabase. The payment summary CSV still uses the database summary view; payment actions use C7.

## 5. Run it locally

1. Download or clone the repository and open `component-12-dashboard-reporting/`.
2. Create a local `config.local.js` beside `index.html` and run the folder with Netlify Dev so the payment function is available:

   ```js
   window.TRAVELMATE_DASHBOARD_CONFIG = {
     supabaseUrl: 'https://YOUR_PROJECT.supabase.co',
     publishableKey: 'YOUR_SUPABASE_PUBLISHABLE_KEY'
   };
   ```

3. Open `index.html` in a browser with internet access. Supabase JS and the fonts are loaded from their CDNs.
4. Sign in with a Supabase Auth user for the same project.

`config.local.js` is ignored by Git. Do not add passwords, tokens or a service-role key to the repository. The deployed site has its own runtime configuration; the local file is not committed.

## 6. Staff sign-in and permissions

Dashboard login uses Supabase Auth's email-and-password sign-in. A row in Component 3's `staff` table is staff information for assignments; by itself, it is not a Supabase Auth account and cannot log anyone in.

For a staff member to view dashboard data, the project owner must ensure that:

- the email exists and is enabled in Supabase Auth for the same project URL configured in the dashboard;
- the staff member has a valid password and any required email confirmation is complete; and
- RLS policies grant that authenticated staff account read access to the required views and underlying tables.

If login says the credentials are invalid, the project owner should confirm the account and reset its password. If login succeeds but a page reports a permission or query error, the project owner should inspect the relevant RLS policy, view access and underlying table grants.

## 7. Payment integration setup

The Netlify site needs these environment variables before payment actions can run:

- `C7_API_KEY`: the rotated Component 7 shared key, stored only in Netlify's server environment
- `SUPABASE_URL`: the shared Supabase project URL
- `SUPABASE_PUBLISHABLE_KEY`: the public publishable key, used by the function to validate the signed-in staff session

The key shared in the chat screenshot must be rotated before configuration. Add its replacement through Netlify's environment-variable settings, then redeploy. Do not put it in `config.js`, `config.local.js`, browser code, GitHub or a public workflow export.

The function validates Supabase Auth and requires a matching active row in `staff`. It supplies the staff ID for verification and allows refunds only for staff with the `Admin` role. C7 remains responsible for payment rules and records. C12 displays C7 error messages to staff.

## 8. Data boundaries and known gaps

- **Payment access:** The C12 payment screen depends on the Netlify function and rotated server key being configured. Until then, payment actions show a setup error. This UI limitation does not make the underlying database read-only; see the current schema security caveat above.
- **Component 2 demo data:** Component 2 reports that its customer and group records currently come from a browser-based demo store. Those records are not automatically available to Component 12 through Supabase. Its package and departure records use the shared database. Customer and group reporting requires those application records to be synchronized into the shared schema.
- **Schema is authoritative:** Component 2's application-level field names are not proof that matching database columns exist. Use Component 3's schema and the actual deployed project as the source of truth.
- **No real payments:** C12 records payment and refund entries through C7 for demonstration and reconciliation; it does not charge cards or transfer money.
- **External assets:** Google Fonts and Supabase JS are loaded from external CDNs, so an internet connection is required.

## 9. Files

| File | Purpose |
|---|---|
| `index.html` | Sign-in screen and dashboard page structure |
| `styles.css` | Responsive layout and visual styles |
| `app.js` | Supabase authentication, read queries, payment pages and CSV export |
| `netlify/functions/c7-payments.js` | Staff-checked server-side proxy for Component 7 payment workflows |
| `netlify.toml` | Netlify function and API route configuration |
| `config.local.js` | Local project URL and publishable key; ignored by Git |
| `.gitignore` | Keeps local runtime configuration out of commits |

## 10. Troubleshooting

| What you see | Check |
|---|---|
| “Dashboard connection config is missing.” | `config.local.js` is present locally and contains the project URL and publishable key. |
| “Invalid login credentials.” | The email and password are valid Supabase Auth credentials for the configured project. A `staff` table row alone is not enough. |
| Login succeeds, but a page fails to load | Check RLS policies, grants and the view/table names in the Component 3 schema. |
| A customer or group record is missing | Confirm that it has been synchronized from Component 2's browser demo store into the shared database. |
| A report is empty | Confirm that the shared database has sample or live rows for that report and that the signed-in user can read them. |
| Payment tools say they are not configured | Add the rotated `C7_API_KEY`, `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` to the Netlify site environment, then redeploy. |
| The active staff record cannot be checked | Confirm the Supabase email matches an active `staff.email` row and that the user's RLS policies allow the function to read it. |

For schema changes, coordinate with Component 3 and update the dashboard queries and this document together.
