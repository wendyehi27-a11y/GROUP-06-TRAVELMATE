# Components 8 and 11: Automated Communication and Supplier Reservations

**Owner:** Suleman Joseph  
**Stack:** n8n (self-hosted), Supabase (Postgres), Gmail, Telegram

These n8n workflows react to changes in the TravelMate database and send the right message using real database data. Every message is recorded in `communication_log`.

## What is in this folder

| Item | Purpose | Trigger |
| --- | --- | --- |
| `TravelMate - 01 New Enquiry.json` | Event 1: acknowledgement email to the customer and a Telegram alert to staff | Supabase database webhook on INSERT into `enquiries`, calling `/webhook/travelmate-new-enquiry` |
| `TravelMate - 02 Reservation Updates.json` | Component 8: staff alert when a reservation is Requested, internal update with the confirmation reference when a supplier Confirms | Supabase database webhook on INSERT and UPDATE of `reservations`, calling `/webhook/travelmate-reservation` |
| `TravelMate - Error Alerts.json` | Telegram alert whenever a workflow fails | n8n Error Trigger |
| `starter-database/` | Draft `schema.sql` and `seed.sql` used for testing. The shared database is owned by Component 3 | Run once in Supabase |

## How the workflows behave

**New enquiry.** Reads the enquiry, its customer and destination. Checks `communication_log` so the same enquiry is never acknowledged twice. Builds the messages, sends the email and the Telegram alert, then logs both.

**Reservation updates.** Reads the reservation, its supplier and booking. A status of `Requested` alerts staff. A status of `Confirmed` sends an internal update that includes the supplier confirmation reference. Before either send, it checks `communication_log` for that booking, event and subject, so a repeat insert or update does not send again. Both events are logged.

**Error alerts.** If either workflow fails, a Telegram message is sent with the workflow name, the failed node, the error, and the execution id.

**Rules.** Statuses and money are decided by the database and by workflow conditions, never by AI. No message states that a payment was received unless the stored payment status is `Fully Paid`. Every message is logged. Event types are exact: `New enquiry`, `Reservation requested`, and `Supplier confirmed`.

## Setup

1. Run `starter-database/schema.sql` (it ends with the Data API grants section) and then `seed.sql` in Supabase.
2. In n8n, import each `.json` file with **Workflows → Import from file**.
3. Create credentials in n8n and select them in the nodes. No secrets are stored in these files:
   - a Supabase API credential (project URL and service role key)
   - a Gmail credential
   - a Telegram bot credential
4. Publish the workflows. In the settings of `TravelMate - 01 New Enquiry` and `TravelMate - 02 Reservation Updates`, set `TravelMate - Error Alerts` as the **Error Workflow**.
5. In Supabase, create two database webhooks (HTTP POST):
   - `travelmate_new_enquiry`: table `enquiries`, event INSERT, URL `https://<your-n8n-public-url>/webhook/travelmate-new-enquiry`
   - `travelmate_reservation`: table `reservations`, events INSERT and UPDATE, URL `https://<your-n8n-public-url>/webhook/travelmate-reservation`
6. Add the header `ngrok-skip-browser-warning` = `true` on both webhooks if n8n is reached through ngrok.

## Test it (sample data only)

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

-- Supplier confirmed (newest reservation)
update reservations
set status = 'Confirmed',
    confirmation_reference = 'HTL-DEMO-001'
where id = (select max(id) from reservations);

-- Repeat of the same confirmation: must stop, no second Telegram
update reservations
set status = 'Confirmed'
where reservation_ref = 'RSV-00001';
```

`Success. No rows returned` in Supabase means the statement worked.

Check the **Executions** tab in n8n, then the email, the Telegram chat, and the `communication_log` table.

Notes from testing:

- `enquiries` has no `requirements` column. Category must be an allowed value such as `Holiday Package`. `Holiday` fails `enquiries_category_check`.
- A reservation needs an existing booking and supplier. Booking `BKG-00001` (id 1) and supplier `Palm Reef Hotel` (id 1, `SUP-0001`) were used in the sample tests.
- A repeat for an enquiry that is already logged stops at the duplicate check and does not send again.
- A repeat update of a reservation that is already logged as `Requested` or `Supplier confirmed` stops at the matching check and does not send again.
- The confirmed event type is exactly `Supplier confirmed`, with a lowercase c.

## Limitations and how they are handled

- **Self-hosted n8n behind a free ngrok tunnel.** Docker and ngrok must be running. If the public URL changes, both Supabase webhooks must be updated.
- **Free tiers** (Gmail, Telegram, Supabase) are fine for sample volumes. Nothing in this project depends on a paid plan.
- **Database webhooks are fire-and-forget.** A missed delivery is not guaranteed to be retried. The duplicate checks in `communication_log` make re-runs safe, nodes that call outside services have Retry On Fail enabled (3 tries, 2000 ms), and any failure triggers a Telegram alert through the error workflow.
- **Sample data only.** No real customers, and payments are records only.

## Status

Working and demonstrated with sample data:

- Event 1, new enquiry: customer acknowledgement and staff alert, with duplicate protection.
- Component 8, reservation requested: staff Telegram alert, with duplicate protection.
- Component 8, supplier confirmed: internal Telegram update with the confirmation reference, with duplicate protection.
- Error alerts: Telegram message when a workflow fails.

Events that depend on other components (quotation sent, booking created, payment recorded, itinerary, support, and the scheduled reminders) will be built once the owners of those components confirm which status change or table write should trigger each message.
