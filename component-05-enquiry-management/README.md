# Component 05 – Customer Enquiry Management

Project:TravelMate – Integrated Travel Booking and Tour Management System  
Component Owner:Obite tega 

Development Tool:Lovable  

Automation Platform:n8n  

Database:Shared Supabase PostgreSQL Database  

 Overview

This component manages customer enquiries from initial submission through staff review, quotation preparation, booking conversion, or closure.

It is designed to help TravelMate staff track customer requests, manage enquiry statuses, record internal notes, and identify enquiries requiring follow-up.

Key Features

- Customer enquiry management
- Enquiry categorization
- Enquiry status tracking
- Customer and travel information management
- Staff notes and enquiry history
- Follow-up management
- Overdue enquiry identification
- Quotation progress tracking

 Shared Database Integration

The component connects to the team's central Supabase database.

 Follow-up Management

The component uses the shared database follow-up view to identify enquiries requiring attention.

The existing follow-up rules include:
- Enquiries with no staff response after 24 hours.
- Enquiries in Quotation Preparation that have remained unchanged for over 48 hours.

The n8n workflow receives enquiry submissions, identifies existing customers or creates new customer records, and saves enquiries to the shared database.

Status: Completed – Functional testing verified

Completed
- Configured the enquiry form to submit through the n8n webhook.
- Verified successful enquiry processing through the n8n workflow.
- Confirmed the enquiry is created and displayed in the TravelMate interface.
- Verified that the enquiry record is saved in Supabase.
- Confirmed successful generation of enquiry reference `ENQ-00023`.

Test Results
- Test enquiry: Component 5 test
- Reference: `ENQ-00023`
- Destination: Dubai
- Travel dates: 15–22 March 2027
- Budget: ₦1,500,000
- n8n execution: #37
- Execution status: Succeeded
- Supabase record: Confirmed

Outcome
The end-to-end test was successful. The enquiry was submitted through the frontend, processed by n8n, displayed in TravelMate, and confirmed in Supabase.

Component 5 is functionally verified and ready for handover, subject to any remaining team review or acceptance requirements.

Lovable Project:https://travel-enquiry-followup-hub.lovable.app/

GitHub Repository: GROUP-06-TRAVELMATE


