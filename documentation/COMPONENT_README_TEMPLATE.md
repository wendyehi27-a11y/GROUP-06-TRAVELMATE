# Component XX – [Component name from the brief]

- **Owner:** [Full name]
- **Tools:** [e.g. Lovable, n8n, Supabase, Python]
- **Live link:** [URL, or "n/a"]
- **Status:** [Complete / In progress / Not started]

---

## 1. What this component does

[Two or three sentences in plain language: what problem it solves for TravelMate and who uses it (customers, staff, managers).]

## 2. Brief requirements covered

List each requirement from this component's section of the capstone brief and how it is met.

| Brief requirement | How it is met | Done? |
|---|---|---|
| [e.g. 5A – Enquiry records store customer, destination, dates…] | [e.g. Enquiry list page reads the `enquiries` table] | ✅ / 🟡 / ❌ |
| | | |

**Required result (from the brief):** "[copy the 'Required result' sentence]"
**How we show it:** [one sentence]

## 3. How it connects to the rest of the system

- **Database tables / views used:** [e.g. `enquiries` (read/write), `enquiry_notes` (write), `v_enquiries_needing_followup` (read)]
- **Functions used:** [e.g. `convert_quotation_to_booking`, or "none"]
- **Receives data from:** [e.g. website form via n8n]
- **Sends data to / triggers:** [e.g. new enquiry webhook → Component 11 email]
- **Access:** [public key + staff login / secret key in n8n. Never paste keys here.]

## 4. How to use or test it

Step-by-step, using sample data only.

1. [e.g. Open the live link and sign in with the demo staff login (ask the database owner)]
2. [e.g. Open Enquiries → select ENQ-00005 → change status to Under Review]
3. **Expected result:** [what should happen, e.g. status saved and the follow-up list updates]

## 5. AI used (if any)

[What the AI does (e.g. summarises destination descriptions, classifies support enquiries), which service, and what is decided by rules instead of AI. Write "None" if not used.]

## 6. Screenshots

[2–4 screenshots of the main screens or workflow, saved in this folder, e.g. `![Enquiry list](screenshots/enquiry-list.png)`]

## 7. Limitations and how they are handled

| Limitation | How it is handled |
|---|---|
| [e.g. Free plan limits, tool restrictions, features not finished] | [workaround or note] |

## 8. Files in this folder

| File | Purpose |
|---|---|
| `README.md` | This document |
| [e.g. `TravelMate - 01 New Enquiry.json`] | [e.g. n8n workflow, import via Workflows → Import from file] |
