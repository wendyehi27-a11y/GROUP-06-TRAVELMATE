# Component 1 — TravelMate Public Website

- **Component:** 1 — Public website
- **Owner:** Omofolawe Isaac
- **Live website:** [Open TravelMate](https://travelmatewebsitebygroup06.netlify.app/)
- **Tools:** HTML, CSS and vanilla JavaScript; Netlify hosting
- **Status:** Public demo deployed; C5 enquiry webhook is configured and awaiting live submission verification

Component 1 introduces TravelMate to prospective travellers. Visitors can explore destinations and sample tour packages, learn about the service, review common questions and submit a travel enquiry.

> Catalogue details, prices, departures, testimonials and contact information are sample content. The enquiry form sends submissions to the configured Component 5 webhook. It does not process payments or confirm bookings.

---

## Contents

1. [Requirements and visitor journey](#1-requirements-and-visitor-journey)
2. [Website sections](#2-website-sections)
3. [Sample catalogue and content](#3-sample-catalogue-and-content)
4. [Enquiry form and integration](#4-enquiry-form-and-integration)
5. [Run it locally](#5-run-it-locally)
6. [Files](#6-files)
7. [Limitations and next steps](#7-limitations-and-next-steps)

---

## 1. Requirements and visitor journey

| Website need | How Component 1 handles it |
|---|---|
| Explain the TravelMate offer | Hero area, brand story, benefits and FAQ |
| Help visitors explore trips | Destination cards and guides, package cards with expandable trip details |
| Capture travel enquiries | Form for contact details, trip type, destination, package, dates, group size, budget and preferences |
| Work on mobile and desktop | Responsive layout and collapsible mobile navigation |
| Connect to the group workflow | Sends a JSON POST to the Component 11 webhook when configured; until then, saves a demo enquiry in local storage |

```mermaid
flowchart TD
  Visitor[Website visitor] --> Browse[Explore destinations and packages]
  Browse --> Form[Complete the enquiry form]
  Form --> Config{Webhook URL configured?}
  Config -->|Yes| C5[Component 5 enquiry intake]
  C5 --> DB[(Shared Supabase database)]
  DB --> C11[Component 11 notifications]
  Config -->|No| Demo[Save in this browser only]
```

The website does not connect directly to Supabase and contains no database key. Component 11 should validate the submitted fields and create or match the customer before inserting the enquiry in the shared database.

## 2. Website sections

| Section | Visitor purpose |
|---|---|
| Hero and navigation | Introduce TravelMate and link to destinations, packages and the enquiry form |
| Destinations | Show five destination cards with expandable destination details |
| Our story | Explain the TravelMate brand promise |
| Packages | Present six sample packages, prices and expandable sample itineraries |
| Group travel | Invite families, friends and teams to plan a group trip |
| Testimonial | Show an illustrative sample quote |
| FAQ | Explain package details, custom trips, group travel and how enquiries work |
| Enquiry form | Collect trip preferences and contact details |
| Footer | Provide navigation and sample contact information |

## 3. Sample catalogue and content

The site shows Zanzibar, Marrakech, Cape Town, Maasai Mara and Dubai, with six sample packages. Catalogue details were prepared from the group seed data and are also written into the static HTML; they are not fetched live from Supabase.

All prices are simulated NGN amounts. Departure dates, available spaces, package conditions, the testimonial and contact information are illustrative content for the capstone demo. Confirm them with the group before presenting them as current travel offers.

Destination photographs load from Unsplash and fonts load from Google Fonts. Those assets require an internet connection.

## 4. Enquiry form and integration

The form collects:

- `full_name`, `email`, `phone`
- `category`, `preferred_destination`, `package_name`
- `number_of_travellers`, `budget`
- `preferred_start_date`, `preferred_end_date`
- `accommodation_preferences`, `additional_requirements`

Before sending, the website adds `status: "New"`, `source: "TravelMate website"` and an ISO `submitted_at` timestamp. It converts the traveller count and budget to numbers; an empty budget is sent as `null`.

### Configure the webhook

The current configured endpoint is `https://tega009.app.n8n.cloud/webhook/travelmate-enquiry`.

1. Deploy the updated website.
2. Submit a test enquiry and confirm Component 5 writes it to the shared `enquiries` table.
3. Confirm the connected notification workflow sends its acknowledgement and staff alert.

`config.js` is a public browser file. Put only the webhook URL there—never a Supabase service-role key, password or other secret.

If the URL is cleared, form submissions are stored under `travelmate-demo-enquiries` in the current browser's local storage. They are not shared with staff or other devices. If the configured webhook returns an error, the visitor sees a retry message and the form does not claim the enquiry was sent.

## 5. Run it locally

1. Open `component-01-website/` in a browser, or use VS Code with the Live Server extension.
2. The Component 5 enquiry webhook is configured in `config.js`; for live testing, use an approved test enquiry and confirm the record and notifications with the component owners.
3. Make sure the browser has internet access for the remote images and fonts.

## 6. Files

| File | Purpose |
|---|---|
| `index.html` | Website sections, package content and enquiry form |
| `styles.css` | Visual design, layout and mobile breakpoints |
| `script.js` | Mobile navigation, package selection and form submission |
| `config.js` | Public webhook URL and browser-safe Supabase settings |
| `README.md` | Component overview, setup, integration contract and limitations |

## 7. Limitations and next steps

- The package catalogue and destination content are static samples, not live database data.
- The C5 webhook URL is configured in source; live delivery still needs an end-to-end check after deployment.
- Local demo enquiries remain in the browser that submitted them and are not visible in Component 12.
- The example `hello@travelmate.example` address and weekday hours are placeholders.
- This website does not accept payments or confirm bookings.
