# Component 03 – Central Database and Record Management

- **Owner:** Aminat Ajagbe
- **Tools:** Supabase (PostgreSQL), free plan
- **Live link:** Supabase project (connection details shared privately by the owner)
- **Status:** Complete – schema, business rules and sample data live
- **Based on:** starter draft by Suleman Joseph (Component 11)

The central database is the single source of truth for TravelMate. The website, the Lovable admin apps, the n8n automations, the scraper and the dashboards all read from and write to this one Supabase project, so customer, booking, supplier and itinerary records stay linked and consistent.

---

## Contents

1. [Brief requirements covered](#1-brief-requirements-covered)
2. [Files and setup](#2-files-and-setup)
3. [How the components connect](#3-how-the-components-connect)
4. [Entity relationship diagram](#4-entity-relationship-diagram)
5. [Tables (data dictionary)](#5-tables-data-dictionary)
6. [Status and category values](#6-status-and-category-values)
7. [Business rules handled by the database](#7-business-rules-handled-by-the-database)
8. [Functions for apps and n8n](#8-functions-for-apps-and-n8n)
9. [Views for follow-ups, reports and dashboards](#9-views-for-follow-ups-reports-and-dashboards)
10. [Security and access](#10-security-and-access)
11. [Sample data](#11-sample-data)
12. [AI used](#12-ai-used)
13. [Screenshots](#13-screenshots)
14. [Notes for other components](#14-notes-for-other-components)
15. [Database webhooks (live project only)](#15-database-webhooks-live-project-only)
16. [Limitations and how they are handled](#16-limitations-and-how-they-are-handled)
17. [Changing the database](#17-changing-the-database)

---

## 1. Brief requirements covered

Brief section: **Component 3 – Central Database and Record Management.**

| Brief requirement | How it is met | Done? |
|---|---|---|
| 3A – Customers: personal details, contact information, travel history | `customers` table (name, email, phone, travel preferences). Travel history from linked `bookings` and `communication_log`, summarised in `v_customer_history`. | ✅ |
| 3B – Destinations: information, attractions, travel descriptions | `destinations` table | ✅ |
| 3C – Packages: details, pricing, dates, available capacity | `packages` + `package_departures` (one row per date, capacity and spaces left calculated automatically) | ✅ |
| 3D – Travel enquiries: customer, destination, preferences, budget, status | `enquiries` + `enquiry_notes`, with the 7 enquiry statuses from the brief | ✅ |
| 3E – Quotations: reference, customer, selected services, cost breakdown, status | `quotations`, total calculated from the cost breakdown, 6 statuses from the brief | ✅ |
| 3F – Bookings: reference, customer, package, dates, travellers, status | `bookings`, created from accepted quotations by `convert_quotation_to_booking()` | ✅ |
| 3G – Suppliers: hotels, transport, tour guides, activity providers | `suppliers` with the 6 supplier categories from the brief | ✅ |
| 3H – Reservations: supplier, booking reference, details, confirmation status | `reservations` with the 6 reservation statuses from the brief | ✅ |
| 3I – Travel itineraries: customer, booking, dates, activities, accommodation, transport | `itineraries` + `itinerary_days` + `preparation_items` | ✅ |
| 3J – Payment records: booking, expected amount, recorded amount, date, status | `payments` + `payment_entries`. Balance and status calculated by rules. No real money processed. | ✅ |
| 3K – Customer support: enquiry reference, category, assigned staff, resolution status | `support_tickets` + `trip_issues` | ✅ |
| Maintain the relationships between customers, bookings, suppliers, packages and itineraries | Foreign keys link every record (see the [diagram](#4-entity-relationship-diagram)). Rules keep capacity and payments consistent. | ✅ |

The brief has no separate "Required result" line for Component 3. **How we show it:** every other component reads from and writes to this one database, and the same customer, booking and supplier records appear across the website, admin apps, automations and dashboards.

---

## 2. Files and setup

| File | What it contains |
|---|---|
| `schema.sql` | All tables, reference numbers, business rules (triggers), functions, views and access policies. Run first, once. |
| `seed.sql` | Part A: catalogue (staff, destinations, packages, departures, suppliers). Part B: sample transactions covering every status in the brief. Run second, once. |

**To build the database on a new Supabase project**

1. Create a free project at [supabase.com](https://supabase.com).
2. Open **SQL Editor → New query**, paste the whole of `schema.sql` and click **Run**.
   If Supabase warns that tables are created without Row Level Security, choose **Run without RLS**. The file switches RLS on for every table itself (section 17 of the file).
3. Open a new query, paste the whole of `seed.sql` and click **Run**.
4. Check the result:

   ```sql
   select * from v_dashboard_enquiries, v_dashboard_bookings, v_dashboard_customers;
   ```

   Expected: 11 enquiries, 1 new, 3 awaiting quotation, 4 converted, 3 confirmed bookings, 1 pending, 1 cancelled, 5 upcoming trips, 11 customers, 1 repeat customer, 2 completed trips.

Both files run as a single transaction: if anything fails, nothing is saved. `seed.sql` stops without changes if the sample data is already loaded.

> Run `seed.sql` **before** Supabase database webhooks are connected to n8n. Otherwise the sample inserts would trigger real emails and Telegram alerts.

---

## 3. How the components connect

```mermaid
flowchart LR
  W["Website<br/>(Component 1)"] -->|enquiry form| N8N["n8n workflows<br/>(Components 8, 11 and others)"]
  L["Lovable admin apps<br/>(Component 2 and others)"] -->|public key + staff login| DB[("Supabase<br/>central database<br/>(Component 3)")]
  N8N -->|secret key| DB
  S["Scraper<br/>(Component 4)"] -->|secret key| DB
  DB -->|database webhooks| N8N
  DB -->|views| D["Dashboards and reports<br/>(Component 12)"]
```

| Component | Connects with | Access |
|---|---|---|
| Website (1) | n8n webhook (does not touch the database directly) | none |
| Lovable admin apps (2 and others) | Supabase URL + public (anon) key | staff login required |
| n8n (8, 11 and other automations) | Supabase URL + secret (service_role) key | full |
| Scraper (4) | Supabase URL + secret key, kept in an environment variable or n8n credential | full |
| Dashboards (12) | the `v_dashboard_…` and report views | staff login or n8n |

Connection details are shared privately by the database owner. They are never stored in this repository.

---

## 4. Entity relationship diagram

```mermaid
erDiagram
  CUSTOMERS ||--o{ ENQUIRIES : makes
  CUSTOMERS ||--o{ QUOTATIONS : receives
  CUSTOMERS ||--o{ BOOKINGS : holds
  CUSTOMERS ||--o{ SUPPORT_TICKETS : raises
  CUSTOMERS ||--o{ GROUP_TRIPS : leads
  CUSTOMERS ||--o{ COMMUNICATION_LOG : "is sent"

  DESTINATIONS ||--o{ PACKAGES : offers
  PACKAGES ||--o{ PACKAGE_DEPARTURES : "runs on"
  PACKAGE_DEPARTURES ||--o{ BOOKINGS : "fills spaces on"
  PACKAGE_DEPARTURES ||--o{ GROUP_TRIPS : hosts
  GROUP_TRIPS ||--o{ GROUP_PARTICIPANTS : includes
  CUSTOMERS |o--o{ GROUP_PARTICIPANTS : "joins as"

  ENQUIRIES ||--o{ ENQUIRY_NOTES : has
  ENQUIRIES ||--o{ QUOTATIONS : "leads to"
  QUOTATIONS ||--o| BOOKINGS : "becomes"

  BOOKINGS ||--|| PAYMENTS : "has one record"
  PAYMENTS ||--o{ PAYMENT_ENTRIES : "made up of"
  BOOKINGS ||--o{ RESERVATIONS : needs
  SUPPLIERS ||--o{ RESERVATIONS : fulfils
  BOOKINGS ||--o| ITINERARIES : "has"
  ITINERARIES ||--o{ ITINERARY_DAYS : "day by day"
  BOOKINGS ||--o{ PREPARATION_ITEMS : "outstanding items"
  BOOKINGS ||--o{ TRIP_ISSUES : "issues during trip"
  BOOKINGS ||--o{ SUPPORT_TICKETS : "about"

  STAFF ||--o{ ENQUIRIES : "assigned to"
  STAFF ||--o{ RESERVATIONS : "responsible for"
  STAFF ||--o{ SUPPORT_TICKETS : handles
```

`scraped_listings` stands alone (market research data). `communication_log` can also link to an enquiry, quotation, booking, payment, reservation or support ticket.

---

## 5. Tables (data dictionary)

Every table has an `id` (internal number). Most also have a readable reference that is generated automatically, such as `CUS-00001` or `BKG-00001`.

### Customers and staff (brief 3A, Component 2A)

| Table | Purpose | Key fields |
|---|---|---|
| `customers` | One row per customer | `customer_ref` (CUS-), `full_name`, `email` (unique, not case-sensitive), `phone`, `travel_preferences` |
| `staff` | TravelMate staff, used for assignments | `full_name`, `email`, `role`, `is_active`, `auth_user_id` (optional link to the staff member's Supabase login) |

Previous bookings and communication history come from the linked `bookings` and `communication_log` rows, summarised in the `v_customer_history` view.

### Catalogue (3B, 3C, Component 2B)

| Table | Purpose | Key fields |
|---|---|---|
| `destinations` | Destination information | `name`, `country`, `location`, `description`, `popular_attractions`, `available_experiences`, `travel_information`, `image_url`, `is_featured` |
| `packages` | Travel packages | `package_ref` (PKG-), `name`, `destination_id`, `duration_days`, `price`, `currency`, `accommodation_details`, `included_activities`, `exclusions`, `booking_conditions`, `status` |
| `package_departures` | Each date a package runs, with its own capacity | `package_id`, `start_date`, `end_date`, `capacity`, `spaces_booked` (automatic), `spaces_available` (calculated), `status` |

### Group travel (Component 2C)

| Table | Purpose | Key fields |
|---|---|---|
| `group_trips` | A group booked on a departure | `group_ref` (GRP-), `package_id`, `departure_id`, `group_leader_id` → customers, `number_of_travellers`, `status`, `leader_registration_complete`, `leader_documents_complete` (the leader's own status; both default to false) |
| `group_participants` | People in the group | `group_trip_id`, `customer_id` (optional link to an existing customer; the same customer cannot be added to a group twice), `full_name`, `email`, `phone`, `registration_complete`, `documents_complete` |

Remaining capacity comes from `package_departures.spaces_available`. When the group leader is also listed in `group_participants`, update the leader's completion status in both places so they stay the same.

### Enquiries and quotations (3D, 3E, Components 5 and 6)

| Table | Purpose | Key fields |
|---|---|---|
| `enquiries` | Every travel enquiry | `enquiry_ref` (ENQ-), `customer_id`, `category`, `destination_id` / `preferred_destination`, `package_id`, preferred dates, `number_of_travellers`, `budget`, `accommodation_preferences`, `additional_requirements`, `status`, `assigned_staff_id`, `enquiry_date`, `last_staff_response_at` |
| `enquiry_notes` | Staff notes on an enquiry | `enquiry_id`, `staff_id`, `note` |
| `quotations` | Quotes sent to customers | `quotation_ref` (QUO-), `enquiry_id`, `customer_id`, package/departure (optional), travel dates, `number_of_travellers`, `selected_services`, `accommodation_cost`, `transport_cost`, `activity_cost`, `other_charges`, `total_estimated_cost` (calculated), `valid_until`, `status` |

### Bookings and payments (3F, 3J, Components 6 and 7)

| Table | Purpose | Key fields |
|---|---|---|
| `bookings` | Confirmed travel bookings | `booking_ref` (BKG-), `customer_id`, `quotation_id`, `package_id` and `departure_id` (both empty for customised trips), `group_trip_id`, travel dates, `number_of_travellers`, `total_amount`, `status`, `outstanding_information` |
| `payments` | One payment **record** per booking, created automatically | `payment_ref` (PAY-), `booking_id`, `customer_id`, `expected_amount`, `amount_recorded` (automatic), `outstanding_balance` (calculated), `last_payment_date`, `last_payment_reference`, `status` (automatic) |
| `payment_entries` | Each payment or refund recorded by staff | `payment_id`, `entry_type` (Payment / Refund), `amount`, `payment_date`, `payment_reference`, `method`, `verified`, `verified_by`, `rejected`, `rejected_by`, `rejected_at` (an entry cannot be both verified and rejected) |

No real money is processed. These are records only.

### Suppliers and reservations (3G, 3H, Component 8)

| Table | Purpose | Key fields |
|---|---|---|
| `suppliers` | Hotels, transport, guides, activity providers | `supplier_ref` (SUP-), `name`, `contact_person`, `email`, `phone`, `category`, `location`, `services_offered` |
| `reservations` | Supplier arrangements for a booking | `reservation_ref` (RSV-), `booking_id`, `supplier_id`, `service_required`, `reservation_date`, `confirmation_reference`, `status`, `responsible_staff_id` |

### Itineraries and preparation (3I, Component 9)

| Table | Purpose | Key fields |
|---|---|---|
| `itineraries` | One itinerary per booking | `itinerary_ref` (ITN-), `booking_id`, `group_trip_id`, `destination_id`, travel dates, `accommodation`, `transport_information`, `tour_guide_supplier_id`, `tour_guide_details`, `important_instructions`, `version`, `last_shared_at` |
| `itinerary_days` | Daily plan | `day_number`, `day_date`, `title`, `activities`, `accommodation`, `transport_notes` |
| `preparation_items` | Outstanding customer requirements | `booking_id`, `item_type`, `description`, `is_resolved` |

### Support and trip issues (3K, Component 10)

| Table | Purpose | Key fields |
|---|---|---|
| `support_tickets` | Customer support enquiries | `ticket_ref` (TKT-), `customer_id`, `booking_id`, `category`, `description`, `priority`, `assigned_staff_id`, `date_received`, `response`, `ai_summary`, `resolution_status` |
| `trip_issues` | Problems before or during a trip | `booking_id`, `issue_type`, `description`, `reported_by`, `status`, `resolution_notes` |

### Market research and communication (Components 4 and 11)

| Table | Purpose | Key fields |
|---|---|---|
| `scraped_listings` | Publicly advertised travel information (analysed by the market research views in section 9) | `source_name`, `source_url`, `destination_name`, `country_location`, `package_name`, `description`, `advertised_price`, `duration_text`, `included_activities`, `accommodation_info`, `experience_category`, `ai_summary`, `date_collected`, `content_hash` and `is_duplicate` (automatic), `price_currency` (3-letter code, tidied automatically) |
| `communication_log` | Every message sent | `customer_id`, `enquiry_id`, `quotation_id`, `booking_id`, `payment_id`, `reservation_id`, `support_ticket_id`, `channel`, `event_type`, `recipient`, `subject`, `message_summary`, `delivery_status`, `sent_at` |

### Data types used

| Kind of data | Type | Why |
|---|---|---|
| Money (prices, costs, payments) | `numeric(12,2)` | Exact amounts to two decimal places, no rounding errors |
| Counts (travellers, capacity, days) | `integer` | Whole numbers |
| Travel dates | `date` | Day only |
| When something happened | `timestamptz` | Date, time and time zone |
| Phone numbers | `text` | Keeps leading zeros, `+`, spaces and country codes |
| Statuses and categories | `text` with a check | Only the exact words from the brief are accepted |

---

## 6. Status and category values

The database rejects any value not listed here. Spelling and capital letters must match exactly.

| Field | Allowed values |
|---|---|
| Enquiry category | Holiday Package, Group Trip, Customised Travel, Accommodation, Transport, Guided Tour, General Travel Enquiry |
| Enquiry status | New, Under Review, Additional Information Required, Quotation Preparation, Quotation Sent, Converted to Booking, Closed |
| Quotation status | Draft, Sent, Awaiting Response, Accepted, Rejected, Expired |
| Booking status | Pending, Confirmed, Awaiting Information, Cancelled, Completed |
| Payment status (automatic) | Not Paid, Partially Paid, Fully Paid, Awaiting Verification, Refunded |
| Supplier category | Accommodation, Transport, Tour Guide, Activities, Event or Attraction Provider, Other Travel Services |
| Reservation status | Not Requested, Requested, Awaiting Confirmation, Confirmed, Rejected, Cancelled |
| Support category | Booking Enquiry, Travel Date Change, Accommodation Issue, Transport Issue, Itinerary Question, Cancellation Request, Travel Documentation, Complaint, General Enquiry |
| Support priority | Low, Medium, High, Urgent |
| Support resolution status | Open, In Progress, Resolved, Closed |
| Preparation item type | Missing Registration Information, Outstanding Documents, Unconfirmed Reservation, Incomplete Travel Instructions, Other |
| Trip issue type | Cancelled Activity, Accommodation Change, Transport Delay, Customer Complaint, Other |
| Trip issue status | Open, Being Handled, Resolved |
| Package status | Draft, Open, Closed |
| Departure status (automatic) | Open, Full, Closed |
| Group trip status | Forming, Confirmed, Cancelled, Completed |
| Staff role | Admin, Agent, Operations, Support, Finance |
| Message channel | Email, Telegram, Slack, SMS, Internal |
| Message delivery status | Sent, Failed, Skipped |

---

## 7. Business rules handled by the database

These run automatically, whichever app or workflow changes the data. Statuses and money are decided by these rules, never by AI.

| Rule | What happens |
|---|---|
| Reference numbers | CUS-, PKG-, GRP-, ENQ-, QUO-, BKG-, PAY-, SUP-, RSV-, ITN- and TKT- numbers are generated on insert. |
| Quotation total | `total_estimated_cost` = accommodation + transport + activity + other charges. |
| Capacity | A booking on a package departure is refused if it would exceed capacity ("Not enough spaces: X available, Y requested"). Booked spaces update automatically and the departure switches between Open and Full. Cancelled bookings free their spaces. |
| Booking details | With a departure, the package and travel dates are filled in automatically, and a departure from a different package is refused. Without a departure (customised trips), a travel start date is required. |
| Payment record | Every new booking automatically gets a payment record with the booking total as the expected amount. |
| Payment status | Recalculated whenever a payment or refund entry changes. Only **verified** entries that were not rejected count: amount recorded = verified payments − verified refunds. Status: any entry still waiting for verification → Awaiting Verification; fully refunded → Refunded; recorded ≥ expected → Fully Paid; recorded > 0 → Partially Paid; otherwise Not Paid. Outstanding balance = expected − recorded. |
| Duplicate scraped listings | A fingerprint of URL + package + destination + price is stored. A repeat is flagged `is_duplicate` and linked to the first copy. |
| Currency codes | `price_currency` on scraped listings is trimmed, upper-cased and common symbols are converted to ISO codes (₦ → NGN, US$ → USD, € → EUR, £ → GBP). |
| Last updated | `updated_at` is refreshed on every change to the main tables. |

---

## 8. Functions for apps and n8n

| Function | Purpose | How to call |
|---|---|---|
| `convert_quotation_to_booking(p_quotation_id)` | Turns an **Accepted** quotation into a booking (Component 6C). Copies customer, package, departure, dates, travellers and total, creates the payment record, checks capacity and sets the enquiry to Converted to Booking. Calling it again for the same quotation returns the existing booking instead of creating a duplicate. | SQL: `select * from convert_quotation_to_booking(1);` <br> Supabase RPC: `convert_quotation_to_booking` with `{"p_quotation_id": 1}` |
| `expire_quotations()` | Sets Sent / Awaiting Response quotations past `valid_until` to Expired. Returns how many changed. Run daily from an n8n Schedule Trigger. | Supabase RPC: `expire_quotations` (no parameters) |
| `is_authorized_payment_staff()` | Returns true when the signed-in user is linked (`staff.auth_user_id`) to an active Admin or Operations staff record. Used by the payment workflows (Component 7). | Supabase RPC: `is_authorized_payment_staff` |

These functions can be called by staff logins and n8n, not by website visitors.

---

## 9. Views for follow-ups, reports and dashboards

Views are ready-made queries. Read them like tables.

| View | Shows | Used by |
|---|---|---|
| `package_availability` | Packages with live dates and spaces left | Website (1), packages (2) |
| `v_customer_history` | Per customer: bookings, active and completed trips, repeat customer flag, enquiries, messages, last contact | Component 2A, dashboard 12E |
| `v_enquiries_needing_followup` | Enquiries with no staff response after 24 hours, or stuck in Quotation Preparation over 48 hours | 5E, automations (11) |
| `v_quotations_expiring` | Sent / Awaiting Response quotes expiring within 3 days or already past their date | 11 (expiry reminder) |
| `v_reservations_awaiting_confirmation` | Reservations Requested or Awaiting Confirmation, with supplier and responsible staff | 8E, 11 |
| `v_booking_payment_summary` | Each booking with amount paid, balance and payment status | 7, payment summary report |
| `v_bookings_not_ready` | Active bookings with outstanding information, incomplete payment, open preparation items or unconfirmed reservations | 7D, 9C |
| `v_upcoming_trips` | Trips starting today or later, with `days_until` | 11 (travel reminder), 12D |
| `v_trips_needing_feedback` | Finished trips with no "Feedback request" logged | 11 (feedback request) |
| `v_dashboard_enquiries` | Total, new, awaiting quotation, converted | 12A |
| `v_dashboard_bookings` | Confirmed, pending, cancelled, upcoming | 12B |
| `v_dashboard_suppliers` | Active suppliers, reservations awaiting confirmation, confirmed arrangements | 12C |
| `v_dashboard_operations` | Upcoming trips, incomplete itineraries, outstanding requirements | 12D |
| `v_dashboard_customers` | Registered customers, repeat customers, completed trips | 12E |

### Market research views (Component 4)

Built on `scraped_listings`. Duplicates are left out of the analysis (they are only counted in the summary and timeline).

| View | Shows |
|---|---|
| `v_research_summary` | One row: total, unique, duplicate and flagged listings, with counts per quality issue, sources, destinations, currencies, first and last collected |
| `v_research_top_destinations` | Most advertised destinations: listings, sources, listings with a usable price, package types, first and last collected |
| `v_research_price_ranges` | Lowest, highest, average and median advertised price per destination, package type and **currency**. `package_type = 'All types'` is the destination total for that currency. |
| `v_research_experience_categories` | Listings per experience category (also used as the package type) |
| `v_research_common_experiences` | Most common activities, split from `included_activities` on commas, semicolons and "and" |
| `v_research_accommodation_trends` | Listings per accommodation type, detected from `accommodation_info` (Hotel, Resort, Riad, Lodge, Tented camp, Villa, Apartment, Guesthouse / B&B, Hostel, Other, Not stated) |
| `v_research_collection_timeline` | Listings collected per day (Africa/Lagos time): total, unique, duplicates, sources, destinations |
| `v_research_recent_activity` | Per source: last collection time, listings and duplicates in the last 7 days, all-time listings |
| `v_research_flagged_listings` | Listings needing review, with the reasons |
| `v_research_listings` | Cleaned base view the others use: tidied names, package type, accommodation type and quality flags per listing |

**How currency is identified.** `advertised_price` holds the number only. The currency goes in `price_currency` as a 3-letter ISO code (NGN, USD, EUR, GBP, ZAR, KES …). On insert or update, the database trims and upper-cases it and converts common forms: `₦` / `naira` → NGN, `US$` → USD, `€` / `euro` → EUR, `£` → GBP, `R` / `rand` → ZAR, `KSh` → KES. A bare `$` is **not** guessed, because it could be US, Canadian or Australian dollars.

**How prices are handled.** Price views only use listings with a price above 0 **and** a valid 3-letter currency code. Each currency is reported on its own row and amounts are never combined or converted.

**What counts as flagged.** A unique listing with any of: missing destination, missing price (empty or 0), a price with no currency, or a currency that is not a 3-letter code.

---

## 10. Security and access

- **Row Level Security is on for every table.**
- **Logged-in staff** have full access to all tables, views and functions.
- **Website visitors (public key, not logged in)** can only read destinations, Open packages and their Open / Full departures, plus the market research listings and `v_research_…` views used by the public research dashboard (Component 4). They cannot see customers, bookings or payments.
- Supabase also gives the public key basic table permissions by default; Row Level Security on every table is what actually blocks access, so it must stay switched on.
- **n8n and the scraper** use the secret key, which bypasses security rules. It is stored only in n8n credentials or environment variables, never in the website, a Lovable app or this repository.
- **Public sign-up is switched off.** Staff logins are created by the database owner in Supabase (Authentication → Users). Demo staff logins are available from the owner for testing and the presentation.
- **Every login needs a matching `staff` record with the same email.** Apps use it to find the signed-in person's `staff_id` (for example, to record who wrote an enquiry note). When a new login is created, add a `staff` row with the same email.
- **No real customer data.** All records are fictional and use `example.com` / `travelmate.example` emails.

---

## 11. Sample data

| Data | Count | Covers |
|---|---|---|
| Staff | 7 | Admin, Operations, Support, plus a staff record for each demo login (`staff.admin@`, `staff.demo@`, `staff.operations@` and `staff.support@travelmate.example`) |
| Destinations | 5 | Zanzibar, Cape Town, Marrakech, Maasai Mara, Dubai |
| Packages / departures | 6 / 9 | Departures from January to April 2027, prices in NGN |
| Suppliers | 8 | Every supplier category |
| Customers | 11 | Including one repeat customer and one group leader |
| Enquiries | 11 | All 7 categories and all 7 statuses |
| Quotations | 8 | All 6 statuses (one expiring in 2 days) |
| Bookings | 8 | All 5 statuses, a 6-person group booking, a customised trip with no package, two completed past trips |
| Payments | 8 | All 5 payment statuses, including an unverified transfer and a refund |
| Reservations | 8 | All 6 reservation statuses |
| Itineraries | 3 | One complete, one partly planned, one without a daily plan |
| Support tickets / trip issues | 6 / 4 | Mixed categories, priorities and statuses |
| Scraped listings | 5 | Demo rows, one flagged as a duplicate |
| Communication log | 7 | Acknowledgements, quotation, booking confirmation, reservation alert, feedback request |

Follow-up dates in the sample data are relative to the day `seed.sql` is run, so the follow-up views always return rows.

---

## 12. AI used

None, by design. Statuses, money, capacity and duplicate detection are decided by database rules, never by AI, so the records stay reliable. The database does provide `ai_summary` columns for components that use AI: destination summaries from scraping (`scraped_listings`, Component 4) and support request summaries (`support_tickets`, Component 10).

---

## 13. Screenshots

**Core tables and their links** (Supabase Schema Visualizer: enquiries, quotations, bookings, packages, destinations)

![Core tables in the Supabase Schema Visualizer](screenshots/schema-core-tables.png)

**Dashboard figures** read from the `v_dashboard_…` views (includes teammates' test records at the time of capture)

![Dashboard view results](screenshots/dashboard-view.png)

**Capacity rule in action:** trying to book 50 travellers on a departure with 6 spaces left is refused, and nothing is saved

![Capacity rule error](screenshots/capacity-rule.png)

---

## 14. Notes for other components

**Website enquiry form (1 → 11).** The n8n workflow should match the customer by email (case-insensitive), or create one, then insert into `enquiries` with status `New`. `package_name` from the form can be matched to `packages.name` to fill `package_id`.

**Lovable apps (2 and others).** Use the existing tables, and don't let Lovable create new tables or change the structure. Use `convert_quotation_to_booking` rather than inserting bookings from quotations by hand.

**Automations (11).**
- Use the follow-up views above as the source for scheduled reminders.
- Before sending, check `communication_log` for the same `event_type` and linked record (enquiry, quotation, booking, payment, reservation or support ticket) to avoid duplicates. Log every message after sending.
- Event names already in use: `New enquiry`, `Quotation sent`, `Booking confirmation`, `Reservation requested`, `Supplier confirmed`, `Feedback request`.
- Never state that a payment was received unless `payments.status` is `Fully Paid`.

**Scraper (4).** Insert into `scraped_listings`. `content_hash`, `is_duplicate` and the currency tidy-up happen automatically, and `date_collected` defaults to the time of insert. Send the price as a plain number in `advertised_price` (no symbols or commas) and the currency as a 3-letter code in `price_currency`. Put the AI category in `experience_category`, since the research views use it as the package type. Only scrape public pages that do not require a login.

**Dashboards (12).** Read the `v_dashboard_…` views for the dashboard cards and the other views for the management reports.

---

## 15. Database webhooks (live project only)

These webhooks call the n8n workflows of other components. They are set up in the live Supabase project (Database → Webhooks) and are **not** in `schema.sql`, because each one points to a team member's own n8n address. If the database is rebuilt, the component owners add them again.

| Webhook | Table and event | Calls |
|---|---|---|
| `travelmate_new_enquiry` | enquiries, insert | Component 11 new enquiry messages |
| `travelmate_quotation` | quotations, insert and update | Component 11 quotation messages |
| `travelmate_booking` | bookings, insert | Component 11 booking confirmation |
| `travelmate_payment` | payments, insert and update | Component 11 payment messages |
| `travelmate_reservation` | reservations, insert and update | Components 8 and 11 reservation alerts |
| `travelmate_itinerary` | itineraries, update | Component 11 itinerary updated message |
| `travelmate_support_ticket` | support_tickets, insert | Component 11 support staff alert |
| `travelmate_support_ai` | support_tickets, insert | Component 10 AI support summary (Google Gemini) |

---

## 16. Limitations and how they are handled

| Limitation | How it is handled |
|---|---|
| **Free projects pause after 1 week of inactivity** (Supabase free plan). | The owner opens the project at least weekly and on the day before the demo. If paused, it can be restored from the Supabase dashboard. |
| **500 MB database limit per project.** | The data is text and numbers only, so the sample data uses a tiny fraction. Photos are stored as image links, not files. |
| **No automatic backups on the free plan.** | `schema.sql` and `seed.sql` in this folder rebuild the whole database in two steps. |
| **All staff logins have the same full access** (no separate permissions per role). | Acceptable for a demo with a small trusted team. Public sign-up is off so only invited staff can log in. Per-role rules can be added later using the `staff.role` column. |
| **No real payments are processed.** | By design (brief requirement). Payments are records entered by staff. |
| **Lists such as attractions and activities are stored as text**, not separate tables. | Keeps the apps and n8n simple. Values are comma-separated text. |
| **Quotations do not expire on their own.** | `expire_quotations()` is run daily from an n8n schedule. |
| **Timestamps are stored in UTC.** | Apps and emails should display them in Africa/Lagos time (UTC+1). |

---

## 17. Changing the database

To keep one consistent database:

1. Don't create tables or change the structure directly in Supabase or from Lovable.
2. Message the database owner with what you need.
3. The owner makes the change in Supabase **and** updates `schema.sql` in this folder, so the file always matches the live database.
