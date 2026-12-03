# TravelMate public website

## Live website

[Open the public TravelMate website](https://rococo-marshmallow-3d6fb4.netlify.app/).

Component 1 of the Group 06 capstone. This responsive website introduces TravelMate, lets visitors browse the seeded destinations and sample package catalogue, and collects travel enquiries.

## Run the website

Open `index.html` in a browser, or open this folder in VS Code and use the Live Server extension.

## Enquiry form

The form sends a JSON `POST` to the n8n webhook URL configured in `config.js`. It does not connect directly to Supabase and contains no database secret. Component 11 should configure its webhook to validate the request, create or match the customer, then insert the enquiry in the shared `enquiries` table with status `New`. The `package_name` field is supplied for the workflow to match against `packages.name` and map to `package_id`.

The submitted fields are `full_name`, `email`, `phone`, `category`, `preferred_destination`, `package_name`, `number_of_travellers`, `budget`, `preferred_start_date`, `preferred_end_date`, `accommodation_preferences`, `additional_requirements`, `status`, `source`, and `submitted_at`.

Until the group supplies an active webhook URL, the form saves demo enquiries in the current browser's local storage and tells the visitor that the shared connection is not configured. It does not send email, process payments, or confirm bookings.

## Sample catalogue

Destinations, package details, prices, departures, and capacities are based on the group `seed.sql` sample records. Prices are simulated NGN amounts. The testimonial and customer-facing company contact details are demo content and should be confirmed by the group before presentation.

Destination photographs load from Unsplash and fonts load from Google Fonts; internet access is needed for those remote assets.
