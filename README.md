# TravelMate – Integrated Travel Booking and Tour Management System

**Group 06 · TechCrush AI Automation Programme · Capstone Project**

TravelMate is a travel and tourism company offering holiday packages, guided tours, group trips, accommodation and customised travel. This project replaces its separate spreadsheets, emails and messaging apps with one connected platform: a public website, staff admin apps, a shared database, automated customer and staff communication, market research from public travel websites, and management dashboards.

> **Status (8 December 2026):** all 12 components are built and connected to the shared database; the website enquiry form connection and final fixes are being completed for today's demo.

---

## Contents

1. [The problem](#1-the-problem)
2. [What we built](#2-what-we-built)
3. [System architecture](#3-system-architecture)
4. [Components](#4-components)
5. [Customer journey (demo flow)](#5-customer-journey-demo-flow)
6. [Tools and technology](#6-tools-and-technology)
7. [Where AI is used](#7-where-ai-is-used)
8. [Getting started](#8-getting-started)
9. [Project rules followed](#9-project-rules-followed)
10. [Limitations and how they are handled](#10-limitations-and-how-they-are-handled)
11. [Repository structure](#11-repository-structure)
12. [Team](#12-team)

---

## 1. The problem

TravelMate customers enquire about destinations, request quotations and book trips. Staff then coordinate hotels, transport providers, tour guides and activity operators. Before this project:

- enquiries, quotations, bookings and travel arrangements lived in separate spreadsheets, emails and messaging apps
- staff struggled to confirm supplier arrangements and track missing customer information
- travellers were not kept consistently updated about their itineraries

TravelMate asked for an integrated platform covering enquiries, quotations, bookings, payment records, suppliers and customer communication.

---

## 2. What we built

A working platform made of 12 connected components, all sharing one central database:

1. A functional travel website
2. A travel package and destination catalogue
3. A central customer, booking and supplier database
4. A travel market research and web scraping system
5. A customer enquiry management system
6. A travel quotation and booking system
7. A booking and payment record management system
8. A supplier and reservation coordination system
9. A travel itinerary management system
10. A customer support and trip management system
11. Automated travel communication and reminders
12. An administrative dashboard and reporting system

---

## 3. System architecture

```mermaid
flowchart LR
  V["Visitors"] --> W["1 · Website<br/>(Netlify)"]
  W -->|enquiry form| E5["5 · Enquiry intake<br/>(n8n)"]
  E5 -->|create or match customer,<br/>save enquiry| DB[("3 · Central database<br/>Supabase")]

  subgraph Apps["Staff apps (staff login)"]
    A2["2 · Customers, packages,<br/>groups (Lovable)"]
    A5["5 · Enquiry dashboard<br/>(Lovable)"]
    A6["6 · Quotation & booking<br/>dashboard (Netlify)"]
    A8["8 · Supplier portal<br/>(Lovable)"]
    A10["10 · Support desk<br/>(Lovable)"]
    A12["12 · Dashboard & reports<br/>(Netlify)"]
  end

  subgraph Flows["n8n workflows"]
    F7["7 · Payment records"]
    F9["9 · Itinerary builder<br/>(n8n + Python)"]
    F10["10 · AI support assistant<br/>(Google Gemini)"]
  end

  Apps <--> DB
  Flows <--> DB
  S["4 · Scraper (n8n)"] -->|public travel listings| DB
  DB -->|research views| R4["4 · Research dashboard<br/>(Lovable, public)"]
  DB -->|database webhooks<br/>+ daily schedules| N["11 · Automated<br/>communication (n8n)"]
  N -->|email| C["Customers"]
  N -->|email + Telegram| T["Staff"]
```

- **One source of truth.** Every component reads from and writes to the same Supabase database, so a customer, booking or supplier record is the same everywhere.
- **Rules live in the database.** Capacity, payment balances and statuses are calculated by database rules, not by individual apps or by AI.
- **Automation reacts to data.** Database webhooks and daily schedules trigger n8n workflows, which send emails and staff alerts and log every message.


---

## 4. Components

| # | Component | Owner | Tools | Live link | Status |
|---|---|---|---|---|---|
| 1 | [Travel website](component-01-website) | Omofolawe Isaac | HTML, CSS, JavaScript, Netlify, Supabase | [Website](https://travelmatewebsitebygroup06.netlify.app/) | 🟡 Deployed; packages and departures load live from the database; enquiry form not yet connected to n8n |
| 2 | [Customer, package and group management](component-02-customer-package-management) | Wendy Ehi | Lovable (React, TypeScript), Supabase | [Staff app](https://travelmate-component-02.lovable.app) | 🟢 Built and connected |
| 3 | [Central database](component-03-central-database) | Aminat Ajagbe | Supabase (PostgreSQL) | Private (shared with the team) | 🟢 Complete |
| 4 | [Market research and web scraping](component-04-market-research) | Wendy Ehi | n8n, Lovable (React, TypeScript), Supabase | [Research dashboard](https://travelmate-component-4.lovable.app/) | 🟢 Collecting listings from public travel sites; research dashboard with analytics and reports |
| 5 | [Customer enquiry management](component-05-enquiry-management) | Obite Tega | Lovable, n8n, Supabase | [Enquiry dashboard](https://travel-enquiry-followup-hub.lovable.app/) | 🟢 Built, connected and tested end to end |
| 6 | [Quotations and bookings](component-06-quotation-bookings) | Obite Tega, Omofolawe Isaac | HTML, CSS, JavaScript, Supabase, n8n, Netlify | [Quotation & booking dashboard](https://travelmate-c6-dashboard.netlify.app/) | 🟡 Dashboard deployed: create quotations, accept or reject, convert to bookings; end-to-end payment workflow still to verify |
| 7 | [Booking and payment records](component-07-payment-management) | Simon Blessing | n8n (hosted), Supabase | 6 n8n endpoints ([details](component-07-payment-management)) | 🟢 Built; joint testing with 11 and 12 left |
| 8 | [Suppliers and reservations](component-08-suppliers-reservations) | Suleman Joseph | Lovable, n8n, Gmail, Telegram | [Supplier portal](https://pixel-perfect-echo-8433.lovable.app/) | 🟢 Built |
| 9 | [Travel itineraries](component-09-itineraries) | Ani Ugwumsinachi | n8n, Python, Supabase | n/a (workflows) | 🟢 Built |
| 10 | [Customer support and trip management](component-10-customer-support%20-trip-management) | Peace Ndukwu | Lovable, n8n, Google Gemini | [Support desk](https://travelmate-tripcare-desk.lovable.app/) | 🟢 Built; every new enquiry summarised and categorised by AI |
| 11 | [Automated communication](component-11-automated-communication) | Suleman Joseph | n8n (self-hosted), Gmail, Telegram | n/a (workflows) | 🟢 All 12 business events built |
| 12 | [Dashboard and reporting](component-12-dashboard-reporting) | Omofolawe Isaac | HTML, JavaScript, Netlify, Supabase Auth | [Staff dashboard](https://travelmatestaffdashboardbygroup06.netlify.app/) | 🟢 Deployed; staff login, 8 reports with CSV export |

Each component folder has its own README with the brief requirements it covers, how it connects to the database, how to test it, and its limitations ([template](documentation/COMPONENT_README_TEMPLATE.md)).

---

## 5. Customer journey (demo flow)

The demo follows one customer from first contact to completed trip, showing how the components work together.

| Step | What happens | Components |
|---|---|---|
| 1 | A visitor browses destinations and packages and submits an enquiry on the website | 1 |
| 2 | n8n matches or creates the customer and saves the enquiry; the customer gets an acknowledgement email and staff get an alert | 5, 3, 11 |
| 3 | Staff review the enquiry on the enquiry dashboard, assign it, add notes and update its status | 5 |
| 4 | Staff create a quotation on the quotation dashboard and record the customer's decision; the customer is notified | 6, 11 |
| 5 | The accepted quotation becomes a booking; package capacity updates automatically and a booking confirmation is sent | 6, 3, 11 |
| 6 | A payment is recorded and verified; the balance and status update and the customer is notified | 7, 11 |
| 7 | Supplier reservations are requested and confirmed in the supplier portal; staff are alerted | 8, 11 |
| 8 | The itinerary and preparation checklist are generated and the customer is sent the itinerary | 9, 11 |
| 9 | Travel reminders go out before departure; a support request is logged and handled with AI assistance | 11, 10 |
| 10 | Managers review dashboards and reports, including market research from scraped travel listings | 12, 4 |

**Still to confirm for the demo:** how a quotation moves from Draft to Sent so the quotation email goes out (step 4), and which screen staff use to record payments (step 6).

---

## 6. Tools and technology

| Tool | Used for | Components | Plan |
|---|---|---|---|
| Supabase (PostgreSQL) | Central database, staff logins, database webhooks | 3 (used by all) | Free |
| Lovable | Staff apps and research dashboard | 2, 4, 5, 8, 10 | Free |
| n8n | Workflows, webhooks, schedules | 4, 5, 6, 7, 8, 9, 10, 11 | Self-hosted (Docker) and a hosted test instance |
| ngrok | Public address for the self-hosted n8n | 8, 11 | Free |
| Python | Itinerary building and setup checks | 9 | Free |
| HTML, CSS, JavaScript | Website and dashboards | 1, 6, 12 | Free |
| Netlify | Website and dashboard hosting | 1, 6, 12 | Free |
| Gmail | Customer and staff emails | 8, 11 | Free |
| Telegram | Staff alerts | 8, 11 | Free |
| GitHub | Code, workflows and documentation | All | Free |
| Google Gemini | AI summaries and suggested categories for support enquiries | 10 | Free tier |

No paid subscriptions or paid APIs are required for any essential feature.

---

## 7. Where AI is used

| Component | AI task | Service | Decided by rules instead |
|---|---|---|---|
| 4 · Market research | Not used yet; the database has `ai_summary` and `experience_category` fields ready for AI summaries and categories | — | Duplicate detection, price ranges |
| 10 · Customer support | Summarise each new support enquiry in one sentence and suggest a category | Google Gemini (via n8n) | Category, priority and resolution status are set by staff |

Statuses, amounts, capacity and payment balances are never decided by AI.

---

## 8. Getting started

1. **Database:** follow the setup in the [Component 3 README](component-03-central-database) (`schema.sql`, then `seed.sql`).
2. **Automations:** import the n8n workflows and create the database webhooks as described in the [Component 11 README](component-11-automated-communication).
3. **Website:** see the [Component 1 README](component-01-website). The enquiry form needs the n8n enquiry webhook address (Component 5) in `config.js`.
4. **Staff apps and dashboard:** open each live link in the [components table](#4-components) and sign in with a demo staff login (available from the team).
5. **Workflows:** each n8n component (4–11) has its workflow files and setup steps in its own folder.

Connection keys and logins are shared privately within the team and are never stored in this repository.

---

## 9. Project rules followed

- Sample information and simulated transactions only. No real customer records.
- Payments are records only. No real payments are processed.
- No paid software subscriptions or paid APIs for essential features; free plans used within their limits.
- Only public web pages are scraped. No logins and no bypassing of website restrictions.
- Every major component demonstrates working functionality.
- Tool limitations are documented below and in each component README.

---

## 10. Limitations and how they are handled

| Limitation | How it is handled |
|---|---|
| Supabase free projects pause after a week of inactivity | The database owner opens the project regularly and before the demo |
| The n8n for Components 8 and 11 runs on a team member's computer (Docker + free ngrok tunnel), so alerts stop if that computer is off or the address changes | The owner keeps it running during the demo; backup recordings of each flow are prepared |
| The website enquiry form is not yet connected to n8n; until it is, submissions stay in the visitor's browser | Connect the Component 5 enquiry webhook in `config.js` and redeploy |
| The supplier portal (8) and support desk (10) ask for the database public key in the browser before first use | Entered once per browser; the secret key is never used in any staff app |
| Itinerary workflows (Component 9) are started manually | Run before the demo; an automatic trigger is listed as a future improvement |
| Scraped prices come in different currencies | Reported per currency as advertised; never converted or combined |
| The research dashboard (4) is public and the scraper's duplicate check is not yet in the workflow | Only public listing data is shown; duplicates are flagged automatically by the database |
| All staff logins have the same access (no per-role permissions) | Acceptable for a small trusted team; public sign-up is disabled |
| Sample emails use `example.com` addresses | n8n redirects them to a test inbox |

---

## 11. Repository structure

```
GROUP-06-TRAVELMATE/
├── component-01-website/
├── component-02-customer-package-management/
├── component-03-central-database/
├── component-04-market-research/
├── component-05-enquiry-management/
├── component-06-quotation-bookings/
├── component-07-payment-management/
├── component-08-suppliers-reservations/
├── component-09-itineraries/
├── component-10-customer-support -trip-management/
├── component-11-automated-communication/
├── component-12-dashboard-reporting/
├── documentation/
└── README.md
```

---

## 12. Team

| Name | Role / components |
|---|---|
| Wendy Ehi | Team lead; Component 2 (customer, package and group management); Component 4 (market research and web scraping) |
| Aminat Ajagbe | Component 3 (central database), documentation and demo presentation |
| Obite Tega | Component 5 (customer enquiry management); Component 6 (quotations and bookings) |
| Simon Blessing | Component 7 (booking and payment records) |
| Suleman Joseph | Component 8 (suppliers and reservations); Component 11 (automated communication) |
| Ani Ugwumsinachi | Component 9 (travel itineraries) |
| Omofolawe Isaac | Component 1 (website); Component 6 (quotation and booking dashboard, with Obite Tega); Component 12 (dashboard and reporting) |
| Peace Ndukwu | Component 10 (customer support and trip management) |
