# Component 05 – Customer Enquiry Management

**Project:** TravelMate – Integrated Travel Booking and Tour Management System  
**Component Owner:** Obite tega 
**Development Tool:** Lovable  
**Automation Platform:** n8n  
**Database:** Shared Supabase PostgreSQL Database  
**Status:** Development in Progress

## Overview

This component manages customer enquiries from initial submission through staff review, quotation preparation, booking conversion, or closure.

It is designed to help TravelMate staff track customer requests, manage enquiry statuses, record internal notes, and identify enquiries requiring follow-up.

## Key Features

- Customer enquiry management
- Enquiry categorization
- Enquiry status tracking
- Customer and travel information management
- Staff notes and enquiry history
- Follow-up management
- Overdue enquiry identification
- Quotation progress tracking

## Shared Database Integration

The component connects to the team's central Supabase database.

Existing shared tables identified:

- `customers`
- `enquiries`
- `enquiry_notes`
- `communication_log`

The component uses the existing shared database schema and does not create duplicate tables.

## Enquiry Categories

- Holiday Package
- Group Trip
- Customised Travel
- Accommodation
- Transport
- Guided Tour
- General Travel Enquiry

## Enquiry Statuses

- New
- Under Review
- Additional Information Required
- Quotation Preparation
- Quotation Sent
- Converted to Booking
- Closed

## Follow-up Management

The component uses the shared database follow-up view to identify enquiries requiring attention.

The existing follow-up rules include:
- Enquiries with no staff response after 24 hours.
- Enquiries in Quotation Preparation that have remained unchanged for over 48 hours.

## Integration

The component is being developed with Lovable, Supabase, and n8n.

The n8n workflow receives enquiry submissions, identifies existing customers or creates new customer records, and saves enquiries to the shared database.

## Current Progress

- [x] Lovable dashboard prototype created.
- [x] Shared Supabase project connection established.
- [x] Staff sign-in tested.
- [x] Shared database tables successfully identified.
- [x] Database schema inspected.
- [ ] Connect dashboard pages to live enquiry records.
- [ ] Test saving enquiry status changes.
- [ ] Test saving staff notes.
- [ ] Complete follow-up page integration.
- [ ] Complete end-to-end testing.
- [ ] Final demonstration and documentation.

## Project Links

**Lovable Project:** Add the project URL here.

**GitHub Repository:** GROUP-06-TRAVELMATE


