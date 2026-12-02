# Components 8 and 11: Supplier Reservations and Automated Communication

**Owner:** Suleman Joseph
**Group:** TravelMate Group 06
**Stack:** n8n (self-hosted, Docker + ngrok), Supabase (Postgres), Lovable, Gmail, Telegram
**Shared database:** Aminat's Supabase project (Component 3)
**Staff portal (Component 8):** https://pixel-perfect-echo-8433.lovable.app

Component 8 lets staff manage suppliers and the supplier reservations for every booking.
Component 11 reacts to changes in the TravelMate database and sends the right email or staff alert using real database data. Every message is recorded in `communication_log`.

---

## 1. Coverage of the brief

### Component 11: Automated Communication and Notifications

| Business event (brief) | Expected communication (brief) | Workflow | Logged as `event_type` |
| --- | --- | --- | --- |
| New travel enquiry | Customer acknowledgement and staff notification | 01 New Enquiry | `New enquiry` |
| Quotation sent | Quotation notification | 07 Quotation Sent | `Quotation sent` |
| Quotation approaching expiry | Follow-up reminder | 10 Daily Customer Reminders | `Quotation expiry reminder` |
| Booking created | Booking confirmation | 06 Booking Created | `Booking confirmation` |
| Outstanding booking information | Customer reminder | 10 Daily Customer Reminders | `Outstanding information reminder` |
| Payment recorded | Payment acknowledgement | 04 Payment Updates (+ 05 Payment Reminders) | `Payment acknowledgement`, `Payment verification pending`, `Payment refund`, `Payment reminder` |
| Reservation requested | Notification to responsible staff | 02 Reservation Updates | `Reservation requested` |
| Supplier confirms reservation | Internal booking update | 02 Reservation Updates | `Supplier confirmed` |
| Travel date approaching | Travel preparation reminder | 10 Daily Customer Reminders | `Travel reminder` |
| Itinerary updated | Updated itinerary notification | 11 Itinerary Updated | `Itinerary updated` |
| Trip completed | Feedback request | 09 Feedback Request | `Feedback request` |
| New support enquiry | Support staff notification | 08 Support Enquiry | `Support enquiry` |

### Component 8: Supplier and Reservation Coordination

| Brief requirement | Where it is delivered |
| --- | --- |
| A. Supplier records | Staff portal → **Suppliers**: add, edit, activate/deactivate (name, contact person, email, phone, category, location, services, notes) |
| B. Supplier categories | Category dropdown and filter with the six brief values |
| C. Reservation management | Staff portal → **Reservations**: booking, supplier, service, reservation date, confirmation reference, status, responsible staff (required) |
| D. Reservation statuses | Row actions: Request, Mark Awaiting Confirmation, Confirm (requires a confirmation reference), Reject, Cancel |
| E. Supplier follow-up | Portal **Awaiting Confirmation** page (oldest first, days waiting) + workflow 02 emails the responsible staff member when a reservation is requested + workflow 03 emails each responsible staff member their waiting reservations every morning |

---

## 2. What is in this folder

Workflows 02 and 03 belong to Component 8 and are stored in the `component-08-suppliers-reservations` folder, together with the staff portal details. They are listed here because they follow the same Component 11 messaging rules.

| File | Purpose | Trigger |
| --- | --- | --- |
| `TravelMate - 01 New Enquiry.json` | Customer acknowledgement + staff alert | Webhook `enquiries` INSERT → `/webhook/travelmate-new-enquiry` |
| `TravelMate - 02 Reservation Updates.json` (in `component-08-suppliers-reservations`) | Requested: email to the responsible staff member + staff alert. Confirmed: internal update with confirmation reference | Webhook `reservations` INSERT, UPDATE → `/webhook/travelmate-reservation` |
| `TravelMate - 03 Supplier Follow-Up.json` (in `component-08-suppliers-reservations`) | Daily email to each responsible staff member with their reservations still Requested or Awaiting Confirmation + staff digest | Schedule, daily 09:00 Africa/Lagos |
| `TravelMate - 04 Payment Updates.json` | Customer email + staff alert for Awaiting Verification, Partially Paid, Fully Paid, Refunded | Webhook `payments` INSERT, UPDATE → `/webhook/travelmate-payment` |
| `TravelMate - 05 Payment Reminders.json` | Customer reminders for unpaid balances + staff digest (3-day skip) | Schedule, daily 09:00 Africa/Lagos |
| `TravelMate - 06 Booking Created.json` | Booking confirmation email + staff alert | Webhook `bookings` INSERT → `/webhook/travelmate-booking` |
| `TravelMate - 07 Quotation Sent.json` | Quotation email with cost breakdown + staff alert, when a quotation becomes Sent | Webhook `quotations` INSERT, UPDATE → `/webhook/travelmate-quotation` |
| `TravelMate - 08 Support Enquiry.json` | Staff alert with priority marker for every new support ticket | Webhook `support_tickets` INSERT → `/webhook/travelmate-support-ticket` |
| `TravelMate - 09 Feedback Request.json` | Feedback request for finished trips + staff digest | Schedule, daily 10:00 Africa/Lagos |
| `TravelMate - 10 Daily Customer Reminders.json` | Quotation expiry, travel date approaching and outstanding information reminders + staff digest | Schedule, daily 09:30 Africa/Lagos |
| `TravelMate - 11 Itinerary Updated.json` | Updated itinerary email (shows what changed) + staff alert | Webhook `itineraries` UPDATE → `/webhook/travelmate-itinerary` |
| `TravelMate - Daily Quotation Expiry.json` | Calls `expire_quotations()` to mark overdue quotations Expired | Schedule, daily |
| `TravelMate - Error Alerts.json` | Telegram alert whenever any workflow fails | n8n Error Trigger |
| `starter-database/` | Original draft `schema.sql` and `seed.sql` | Historical only. The live database is owned by Component 3 |

---

## 3. How the workflows behave

All workflows follow the same pattern:

**Trigger → read the real records → duplicate check → build message → send → log**

- **Real data only.** Every name, reference, date and amount is read from the database at send time. Money and statuses are never decided by AI.
- **Change filters.** Workflows that listen to UPDATE events (04, 07, 11) first inspect the old and new row and continue only when a meaningful change happened (for example, a quotation *becoming* Sent, or a customer-facing itinerary field changing). Edits that change nothing important are ignored.
- **Duplicate protection.** Before sending, workflows check `communication_log` for the same `event_type` and linked record (enquiry, quotation, booking, reservation or support ticket). Scheduled reminders skip anything already reminded: quotation expiry, travel and feedback once per record; outstanding information and payment reminders at most every 3 days.
- **Payment wording rule.** A payment is only described as received when `payments.status` is exactly `Fully Paid`.
- **Missing email addresses.** If a customer or staff member has no email, the email is skipped, staff are still alerted, and the log records what happened (`Skipped` where relevant).
- **Digests.** Scheduled workflows send one email per customer and one Telegram digest per run (a Merge node collects both branches so the digest is sent once).
- **Sample addresses.** Sample `@example.com` and `.example` addresses are redirected to a test inbox so the demo works without real customers. The staff alert still shows the original address.
- **Logging.** Every email and Telegram message is written to `communication_log` with the linked customer, booking, enquiry, quotation, reservation or support ticket.
- **Errors.** Every workflow uses `TravelMate - Error Alerts` as its error workflow. Nodes that call external services retry 3 times, 2 seconds apart.

---

## 4. Staff portal (Component 8)

Built in Lovable, connected directly to the shared Supabase database (no Lovable Cloud, no new tables).

- **Suppliers:** list with search and category filter; add and edit suppliers; activate or deactivate.
- **Reservations:** list with search and status filter; new reservation form (booking, supplier, service, date, responsible staff required); row actions to change status. Confirm requires a confirmation reference and sets `confirmed_at`. Reject or Cancel clears the confirmation reference and date.
- **Awaiting Confirmation:** reservations that are Requested or Awaiting Confirmation, oldest first, with supplier email, days waiting, responsible staff and a Confirm button.
- **Access:** staff email and password login (no public sign-up). The **DB Key** button stores the database **public (anon) key** in the browser. The secret service_role key must never be entered in the portal.

Changes made in the portal trigger the Component 11 workflows automatically: a new Requested reservation emails the responsible staff member and alerts staff; a Confirmed reservation sends the internal update.

---

## 5. Setup

1. The live database is Aminat's shared Supabase project. Do **not** run `schema.sql` or `seed.sql` on it.
2. In n8n, import each `.json` file with **Workflows → Import from file**.
3. Create these credentials in n8n and select them in the nodes (no secrets are stored in these files):
   - Supabase API (project URL + service_role key, kept only in n8n)
   - Gmail OAuth2
   - Telegram Bot
4. In each workflow's **Settings**: Timezone `Africa/Lagos`, Error Workflow `TravelMate - Error Alerts`, save successful and failed production executions. The n8n server's default timezone is not Lagos, so this setting is required for the scheduled workflows.
5. Publish every workflow.
6. In Supabase → Database Webhooks, create these HTTP POST webhooks with headers `Content-Type: application/json` and `ngrok-skip-browser-warning: true`:

| Webhook | Table | Events | URL |
| --- | --- | --- | --- |
| `travelmate_new_enquiry` | `enquiries` | INSERT | `https://<n8n-public-url>/webhook/travelmate-new-enquiry` |
| `travelmate_reservation` | `reservations` | INSERT, UPDATE | `https://<n8n-public-url>/webhook/travelmate-reservation` |
| `travelmate_payment` | `payments` | INSERT, UPDATE | `https://<n8n-public-url>/webhook/travelmate-payment` |
| `travelmate_booking` | `bookings` | INSERT | `https://<n8n-public-url>/webhook/travelmate-booking` |
| `travelmate_quotation` | `quotations` | INSERT, UPDATE | `https://<n8n-public-url>/webhook/travelmate-quotation` |
| `travelmate_support_ticket` | `support_tickets` | INSERT | `https://<n8n-public-url>/webhook/travelmate-support-ticket` |
| `travelmate_itinerary` | `itineraries` | UPDATE | `https://<n8n-public-url>/webhook/travelmate-itinerary` |

---

## 6. Test it (sample data only)

Tell Aminat and the owner of the table before inserting or updating rows on the shared database.

```sql
-- 01 New enquiry
insert into enquiries (customer_id, destination_id, category, status, number_of_travellers, budget)
values (1, 1, 'Holiday Package', 'New', 2, 1500000);

-- 07 Quotation sent (create as Draft, then mark Sent)
insert into quotations (enquiry_id, customer_id, destination_id, travel_start_date, travel_end_date,
  number_of_travellers, selected_services, accommodation_cost, transport_cost, activity_cost,
  other_charges, valid_until, status, created_by)
values (1, 1, 1, '2027-03-10', '2027-03-15', 2, 'TEST - Zanzibar beach stay',
  1200000, 300000, 250000, 50000, current_date + 14, 'Draft', 1)
returning id;
update quotations set status = 'Sent' where id = <returned id>;

-- 08 Support enquiry
insert into support_tickets (customer_id, category, description, priority, resolution_status)
values (7, 'Travel Documentation', 'TEST - Which documents do I need?', 'High', 'Open');

-- 11 Itinerary updated
update itineraries set transport_information = 'Private airport transfer', version = version + 1
where id = 1;
```

- **02 Reservation updates:** in the staff portal, create a reservation with status Requested, then Confirm it with a reference.
- **04 Payment updates:** record a payment entry in the Component 7 payments app.
- **06 Booking created:** accept a quotation and call `convert_quotation_to_booking`.
- **03, 05, 09, 10 (scheduled):** open the workflow and click **Execute workflow**. A second run must send nothing (duplicate protection).

Check the n8n **Executions** tab, the Gmail test inbox, the Telegram chat and the `communication_log` table.

---

## 7. Limitations and how they are handled

| Limitation | How it is handled |
| --- | --- |
| Self-hosted n8n behind a free ngrok tunnel | Docker and ngrok must be running. If the public URL changes, every Supabase webhook URL must be updated |
| Database webhooks are fire-and-forget | Duplicate checks against `communication_log` make re-runs safe; retries on external calls; failures trigger the error workflow |
| 04 Payment Updates has no `communication_log` duplicate check | It relies on "status or amount actually changed". A repeated webhook for the same change could resend the payment email |
| `payment_id` is not filled on 04/05 log rows | Payment messages are linked by `booking_id` and `customer_id` |
| Staff alerts also go to one shared Telegram chat | Responsible staff are emailed directly for new reservations (02) and every morning while a reservation is still waiting (03) |
| `communication_log` has no `itinerary_id` column | Itinerary messages are linked by `booking_id` and `customer_id`; the itinerary reference is in the subject and summary |
| Changes to `itinerary_days` only (day-by-day plan) do not trigger 11 | 11 watches the main itinerary fields and the version number; staff raise the version to re-issue an itinerary |
| Sample customers use `example.com` addresses | Redirected to a test inbox; the log records the address the email was actually sent to |
| Free tiers (Gmail, Telegram, Supabase, Lovable) | Sufficient for sample volumes. Supabase free projects pause after a week without activity; Lovable builds use limited credits |
| n8n server default timezone is not Lagos | Every scheduled workflow sets Timezone = Africa/Lagos; date maths in reminders uses Lagos time |
| Travel date reminder | Built and wired like the other reminders; sends only when a booking starts within 7 days |
| Sample data only | No real customers, suppliers or payments. Payments are records only |

---

## 8. Status

**Built and demonstrated with sample data**

- Component 8 staff portal: suppliers, reservations, status actions, Awaiting Confirmation page
- All 12 Component 11 business events, logged in `communication_log`
- Duplicate protection on every event
- Daily quotation expiry job and global error alerts
