# Components 8 and 11: Automated Communication and Supplier Reservations

**Owner:** Suleman Joseph  
**Stack:** n8n (self-hosted), Supabase (Postgres), Gmail, Telegram  
**Shared database:** Aminat’s Supabase project (Component 3)

These n8n workflows react to changes in the TravelMate database and send the right message using real database data. Every message is recorded in `communication_log`.

## What is in this folder

| Item | Purpose | Trigger |
| --- | --- | --- |
| `TravelMate - 01 New Enquiry.json` | Customer acknowledgement email + staff Telegram alert | Database webhook on `enquiries` INSERT → `/webhook/travelmate-new-enquiry` |
| `TravelMate - 02 Reservation Updates.json` | Staff alert when a reservation is Requested; internal update when a supplier Confirms | Database webhook on `reservations` INSERT and UPDATE → `/webhook/travelmate-reservation` |
| `TravelMate - 03 Supplier Follow-Up.json` | Daily Telegram digest of reservations still Requested or Awaiting Confirmation | Schedule Trigger daily at 9:00 AM (Africa/Lagos) |
| `TravelMate - 04 Payment Updates.json` | Customer email + staff Telegram alert when a payment status changes | Database webhook on `payments` INSERT/UPDATE → `/webhook/travelmate-payment` |
| `TravelMate - 05 Payment Reminders.json` | Daily customer reminder emails + staff digest for unpaid balances (skips bookings reminded in the last 3 days) | Schedule Trigger daily at 9:00 AM (Africa/Lagos) |
| `TravelMate - Daily Quotation Expiry.json` | Calls `expire_quotations()` to mark overdue quotations as Expired | Schedule Trigger daily |
| `TravelMate - Error Alerts.json` | Telegram alert whenever any workflow fails | n8n Error Trigger |
| `starter-database/` | Original draft `schema.sql` and `seed.sql` used for early testing | Historical only — the live database is owned by Component 3 |

## How the workflows behave

**New enquiry.** Reads the enquiry, customer and destination. Checks `communication_log` so the same enquiry is never acknowledged twice. Sends the email and Telegram alert, then logs both.

**Reservation updates.** Reads the reservation, booking and supplier. `Requested` sends a staff alert. `Confirmed` sends an internal update that includes the confirmation reference. Both branches check `communication_log` before sending.

**Supplier follow-up.** Reads the view `v_reservations_awaiting_confirmation` and sends one Telegram digest listing every reservation that is still waiting.

**Payment updates.** Handles the four actionable statuses: Awaiting Verification, Partially Paid, Fully Paid, Refunded. Never states that a payment was received unless the status is exactly `Fully Paid`.

**Payment reminders.** Finds payments with an outstanding balance, skips any booking that already received a “Payment reminder” in the last 3 days, sends the customer email, then a staff digest, and logs every message.

**Rules.** Statuses and money come only from the database or from workflow conditions. AI is never used to decide them. Every message is logged. Sample `@example.com` addresses are redirected to a test inbox.

## Setup

1. The live database is Aminat’s shared Supabase project. Do not run `schema.sql` or `seed.sql` on it.
2. In n8n, import each `.json` file with **Workflows → Import from file**.
3. Create credentials in n8n and select them in the nodes (no secrets are stored in these files):
   - Supabase API credential (project URL + service_role key)
   - Gmail OAuth2 credential
   - Telegram Bot credential
4. Publish the workflows. Set `TravelMate - Error Alerts` as the **Error Workflow** on every other workflow.
5. In Supabase, create the database webhooks (HTTP POST) with headers `Content-Type: application/json` and `ngrok-skip-browser-warning: true`:
   - `travelmate_new_enquiry` — table `enquiries`, event INSERT → `https://<n8n-public-url>/webhook/travelmate-new-enquiry`
   - `travelmate_reservation` — table `reservations`, events INSERT and UPDATE → `https://<n8n-public-url>/webhook/travelmate-reservation`
   - `travelmate_payment` — table `payments`, events INSERT and UPDATE → `https://<n8n-public-url>/webhook/travelmate-payment`
6. Workflow time zones that need exact local time should be set to `Africa/Lagos` in the workflow Settings.

## Test it (sample data only)

Tell Aminat before inserting or updating any rows on the shared database.

```sql
-- New enquiry
insert into enquiries (
  customer_id, destination_id, category, status,
  number_of_travellers, budget
) values (
  1, 1, 'Holiday Package', 'New',
  2, 1500000
);

-- Reservation requested
insert into reservations (
  booking_id, supplier_id, service_required, status
) values (
  1, 1, 'Hotel stay', 'Requested'
);

-- Supplier confirmed
update reservations
set status = 'Confirmed',
    confirmation_reference = 'HTL-DEMO-001'
where id = (select max(id) from reservations);

-- Payment status change (example: mark a payment Fully Paid)
update payments
set status = 'Fully Paid',
    amount_recorded = expected_amount
where payment_ref = 'PAY-00001';
```

Check the **Executions** tab in n8n, the Gmail inbox, the Telegram chat, and the `communication_log` table.

## Limitations and how they are handled

- **Self-hosted n8n behind a free ngrok tunnel.** Docker and ngrok must be running. If the public URL changes, every Supabase webhook URL must be updated.
- **Free tiers** (Gmail, Telegram, Supabase) are sufficient for sample volumes.
- **Database webhooks are fire-and-forget.** Duplicate checks against `communication_log` make re-runs safe. Nodes that call external services have Retry On Fail (3 tries, 2000 ms). Any failure triggers the error workflow.
- **Sample data only.** No real customers. Payments are records only.
- **Scheduled workflows** use the workflow Timezone setting (set to `Africa/Lagos` where exact local time matters).

## Status

**Built and demonstrated with sample data**

- New enquiry (customer email + staff alert) with duplicate protection
- Reservation requested and Supplier confirmed with duplicate protection
- Supplier follow-up daily digest
- Payment updates for all four actionable statuses with correct wording
- Payment reminders with 3-day duplicate protection
- Daily quotation expiry job
- Global error alerts

**Still to build (Component 11 remaining events)**

- Quotation sent
- Quotation nearing expiry reminder (customer email)
- Booking created confirmation
- Outstanding booking information reminder
- Travel date approaching reminder
- Itinerary updated
- Trip completed feedback request
- New support enquiry staff alert

These will be added as the relevant tables and status changes become available on the shared database.
