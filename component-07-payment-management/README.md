# Component 07 – Booking and Payment Record Management

**Owner:** Simon Blessing
**Tools:** n8n, Supabase (shared TravelMate database)
**Connected to shared database:** Yes
**Status:** Done. All 6 endpoints built and published. Left: joint testing with C12's screens and C11's messages for the demo.

C7 owns the payment records and the rules around them. It gives the admin screens (C12) six n8n endpoints to record, verify, correct and list payments, record refunds, and list bookings that aren't ready. C7 sends no messages: C11 listens to the `payment_entries` table and sends all payment emails.

No real money is processed. Payments are records entered by staff.

## Files

| File | Endpoint | Method | What it does |
| --- | --- | --- | --- |
| `01-record-payment.json` | `https://n8n-test.bc-compute.cloud/webhook/c7/record-payment` | POST | Records a payment (saved as not yet verified) |
| `02-record-refund.json` | `https://n8n-test.bc-compute.cloud/webhook/c7/record-refund` | POST | Records a refund. Admin only, saved as verified |
| `03-verify-payment.json` | `https://n8n-test.bc-compute.cloud/webhook/c7/verify-payment` | POST | Verifies a payment. Sets the booking to Confirmed when it becomes fully paid |
| `04-update-payment.json` | `https://n8n-test.bc-compute.cloud/webhook/c7/update-payment` | POST | Corrects a payment that isn't verified yet |
| `05-payments.json` | `https://n8n-test.bc-compute.cloud/webhook/c7/payments` | GET | Lists: `?unverified=true`, `?booking_ref=BKG-00002`, `?status=Partially%20Paid`, or all bookings |
| `06-bookings-not-ready.json` | `https://n8n-test.bc-compute.cloud/webhook/c7/bookings-not-ready` | GET | Bookings with missing information or incomplete payments |

## How it works

```
Screen (C12) ──► n8n endpoint (C7) ──► checks the rules ──► writes payment_entries ──► Supabase updates payments
                                                                                    └──► C11 sends the message
```

- C7 writes only to `payment_entries`, plus `bookings.status` (set to Confirmed when a booking is fully paid).
- Supabase recalculates `payments` automatically: amount recorded, outstanding balance and status (Not Paid, Partially Paid, Fully Paid, Awaiting Verification, Refunded).
- Lists are read from the `v_booking_payment_summary` and `v_bookings_not_ready` views.

## Rules enforced

- Overpayments are blocked. Nothing is refunded automatically.
- No new payments on cancelled bookings. Admins can still record refunds.
- Only an admin can record a refund, and never more than the verified amount paid.
- Verified payments are locked and can't be edited. Nothing is deleted.
- Amount above 0; date today or earlier; method `Bank Transfer`, `Cash` or `Card`; payment reference not already used on the booking.

## Request and reply

Every request needs the header `x-travelmate-key` (ask the owner for the value).

Example: record a payment.

```json
{
  "booking_ref": "BKG-00002",
  "amount": 200000,
  "payment_date": "2026-11-26",
  "payment_reference": "TRX-001",
  "method": "Bank Transfer"
}
```

Replies:

```json
{ "ok": true, "data": { } }
{ "ok": false, "error": "OVERPAYMENT", "message": "The most you can record is ₦300,000" }
```

Errors return HTTP 400. Full request bodies, error codes and a demo flow are in the testing guide: [C7 Payment Endpoints – Testing Guide](https://docs.google.com/document/d/1uVVuyR0t-KusFH6yVFzFm5Rn32g83x4t/edit?usp=drivesdk&ouid=109945286075918301269&rtpof=true&sd=true).

## Import into n8n

1. Open n8n → **Create workflow**.
2. Open a `.json` file in a text editor, copy everything, and paste it onto the canvas (**Ctrl+V**).
3. Reconnect the credentials: `Supabase – TravelMate` (Supabase API) and `C7 API key` (Header Auth). The files hold credential names only, no secrets.
4. **Publish**.
