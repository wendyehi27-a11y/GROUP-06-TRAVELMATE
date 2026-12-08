# Component 6 — TravelMate Quotation & Booking Dashboard

- **Component:** 6 — Travel quotation and booking management
- **Owner:** Obite Tega, Omofolawe Isaac
- **Live dashboard:** [TravelMate Quotation & Booking Dashboard](https://travelmate-c6-dashboard.netlify.app/)
- **Database:** Component 3 shared Supabase project
- **Tools:** HTML, CSS and vanilla JavaScript; Supabase Auth and REST API; Netlify hosting
- **Status:** Staff dashboard deployed; live data requires an authorized Supabase Auth account
- **Access model:** Supabase Auth + the shared database's Row Level Security (RLS)

Component 6 prepares travel quotations, tracks customer decisions and converts accepted quotations into bookings. The dashboard reads customers, packages, departures, quotations and bookings from the shared TravelMate database.

> The browser uses the Supabase publishable key and the signed-in staff member's session. It does not contain a staff password or service-role key. The sample preview uses fictional records and does not change the shared database.

---

## Contents

1. [What the dashboard covers](#1-what-the-dashboard-covers)
2. [How it works](#2-how-it-works)
3. [Pages and data sources](#3-pages-and-data-sources)
4. [Quotation and booking rules](#4-quotation-and-booking-rules)
5. [Run it locally](#5-run-it-locally)
6. [Staff sign-in and permissions](#6-staff-sign-in-and-permissions)
7. [Data boundaries and known gaps](#7-data-boundaries-and-known-gaps)
8. [Files](#8-files)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. What the dashboard covers

| Dashboard area | What staff can do |
|---|---|
| Overview | Review quotation and booking counts, estimated value and recent quotation activity |
| Quotations | Search, filter, sort and review quotation records and statuses |
| Create quotation | Select a customer, package and departure; enter travellers, travel dates, validity and itemized costs; save a draft |
| Quotation status | Mark a live quotation Accepted or Rejected |
| Booking conversion | Convert an Accepted quotation with the shared `convert_quotation_to_booking` database function |
| Bookings | Review booking references, customers, package, dates, traveller count, total and status |
| Customers | Review customer records and counts of related quotations and bookings |
| Packages | Browse package prices, destinations, status and open departures |

Amounts use NGN formatting and dates display in the Africa/Lagos locale.

## 2. How it works

```mermaid
flowchart LR
  Staff[TravelMate staff] -->|email and password| Auth[Supabase Auth]
  Dashboard[Component 6 dashboard] -->|publishable key + staff session| RLS[Supabase RLS]
  Auth --> RLS
  RLS --> DB[(Component 3 shared database)]
  Dashboard -->|create and update quotations| DB
  Dashboard -->|convert accepted quotation| RPC[convert_quotation_to_booking]
  RPC --> DB
```

1. Staff sign in with a Supabase Auth account for the shared TravelMate project.
2. The browser loads customer, package, departure, quotation and booking records through the Supabase REST API.
3. Creating a quotation or changing its status sends an authenticated request to the shared database.
4. Booking conversion calls the existing `convert_quotation_to_booking` RPC. The database checks that the quotation is Accepted, enforces departure capacity, creates the booking and prevents a second booking for the same quotation.

The configured project URL and publishable key were checked against the shared project's public package endpoint. Live staff sign-in and private record access still depend on a valid staff account and the deployed RLS rules.

## 3. Pages and data sources

| Page / feature | Database objects used |
|---|---|
| Overview | `quotations`, `bookings` |
| Quotations | `quotations`, related `customers` and `packages` |
| Create quotation | `customers`, `packages`, `package_departures`, `quotations` |
| Booking conversion | `convert_quotation_to_booking` RPC; writes `bookings` and updates the linked enquiry when applicable |
| Bookings | `bookings`, related `customers`, `packages` and `quotations` |
| Customers | `customers`, related quotation and booking counts |
| Packages | `packages`, `destinations`, `package_departures` |

These objects are defined by the shared schema in [`component-03-central-database/schema.sql`](../component-03-central-database/schema.sql).

## 4. Quotation and booking rules

- A quotation is saved with status `Draft`; the database calculates its estimated total from accommodation, transport, activity and other costs.
- Only an `Accepted` quotation can be converted to a booking.
- The database returns the existing booking if the same quotation is converted again, and the unique `bookings.quotation_id` prevents duplicates.
- A selected departure must belong to the selected package. The database checks available capacity when creating the booking.
- Payment records are not charged or verified by this dashboard. Staff payment verification and customer notifications remain separate Component 6 work.

## 5. Run it locally

1. Open `component-06-quotation-bookings/` in VS Code.
2. Use VS Code Live Server or another local static server. Browser sign-in and Supabase requests may not work when opening the file directly with a `file://` URL.
3. Sign in with a Supabase Auth staff account to load shared data.
4. To see the interface without changing shared records, use **Open a sample preview** on the sign-in page.

The project URL and publishable key are in `config.js`. The publishable key is intended for browser use; never put a staff password, access token or service-role/secret key in this file.

## 6. Staff sign-in and permissions

Sign-in uses Supabase Auth email and password. A row in the `staff` table alone is not an Auth account. The staff member must exist and be enabled in Supabase Auth for the same project configured in `config.js`.

The signed-in account also needs RLS permissions for the C6 tables and RPC. If sign-in succeeds but records fail to load or a write is rejected, the project owner should check the deployed RLS policies and function permissions. The publishable key does not grant staff access by itself.

**Schema access caveat:** the checked-in Component 3 schema currently grants broad table privileges and an all-operations policy to the `authenticated` role. The sign-in screen is not a substitute for database authorization. Before using real customer records, confirm the deployed project restricts those permissions to authorized staff and does not allow unrestricted staff registration.

## 7. Data boundaries and known gaps

- The sample preview uses made-up records and does not persist changes.
- Live quotation, status and booking operations require a working staff sign-in and suitable RLS permissions.
- The dashboard does not edit or delete existing quotations, change booking statuses, verify payments, process real payments or send payment notifications.
- The C6 README's outstanding payment-verification and notification work remains open for the relevant backend and workflow owners.
- Confirm the deployed database policies provide only the access intended for authorized staff before using real customer records.

## 8. Files

| File | Purpose |
|---|---|
| `index.html` | Staff sign-in and dashboard structure |
| `styles.css` | Responsive dashboard styling |
| `app.js` | Supabase sign-in, data queries, quotation creation/status, booking conversion and page rendering |
| `config.js` | Shared Supabase project URL and browser-safe publishable key |
| `README.md` | Setup, features, data rules and known limitations |

## 9. Troubleshooting

| What you see | Check |
|---|---|
| “Invalid login credentials” | Confirm the email and password belong to an enabled Supabase Auth account in the configured TravelMate project. |
| Sign-in works but records do not load | Check the signed-in user's RLS permissions and the table/view names in Component 3's schema. |
| “Invalid API key” | Confirm the project URL and publishable key in `config.js` come from the same Supabase project. |
| Quotation creation is rejected | Check required customer/package fields, the selected departure and the user's write permissions. |
| Booking conversion is rejected | Confirm the quotation status is `Accepted` and its selected departure still has capacity. |
| Package or departure list is empty | Confirm the shared database has open packages/departures and that staff can read them. |

For schema or access-policy changes, coordinate with Component 3 and keep the dashboard queries and this guide aligned with the deployed database.
