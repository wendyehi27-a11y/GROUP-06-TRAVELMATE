# Component 12 — Admin Dashboard and Reporting

## Live dashboard

[Open the public dashboard sign-in page](https://playful-torte-ac9176.netlify.app/). Staff must sign in with their Supabase Auth account to view data.

Read-only staff dashboard built with the TravelMate project’s existing HTML, CSS and JavaScript stack. It signs staff into Supabase and reads the shared dashboard views, operational views and C8/C11 tables. It never calls the Supabase database-webhook URLs or writes payment, booking, reservation or communication data.

## Run locally

Open `index.html` in a browser with internet access. Supabase JS is loaded from jsDelivr. The local `config.local.js` file supplies the Supabase project URL and publishable key; it is ignored by Git. Staff sign in with their Supabase Auth account. Do not put a password or service-role key in this folder.

## Included views

- Overview cards for enquiries, bookings, suppliers, operations and customers.
- Enquiry follow-up, bookings-not-ready, upcoming trips and supplier reservation lists.
- Read-only payments, communications and customer lists.
- Eight CSV-exportable reports: enquiries, bookings, destinations, packages, supplier reservations, customer activity, travel operations and payment summaries.

Times are displayed in Africa/Lagos time. Payment actions are not part of this read-only first pass; use the Component 7 contract when adding those through an approved protected integration.
