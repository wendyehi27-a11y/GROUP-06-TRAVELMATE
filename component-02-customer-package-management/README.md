COMPONENT 02 – CUSTOMER, PACKAGE AND GROUP MANAGEMENT

Project: TravelMate – Integrated Travel Booking and Tour Management System
Component: Component 02
Developer: Wendy Ehi
Development Platform: Lovable
Database: Shared Supabase Database
Repository: TravelMate Component 02 GitHub Repository

1. Introduction

Component 02 of the TravelMate project focuses on managing customers, travel packages and tour groups.

The component provides an administrative interface through which authorised staff can manage customer records, create and maintain travel packages, organise tour groups and assign customers to groups.

It forms part of the wider TravelMate system and connects to the team’s shared Supabase database.

2. Objectives

The objectives of Component 02 are to:

* Provide a central interface for customer management.
* Enable authorised staff to create and update travel packages.
* Support the creation and management of tour groups.
* Allow customers to be assigned to and removed from groups.
* Apply validation rules to prevent invalid records and group assignments.
* Provide dashboard information for monitoring customers, packages and groups.
* Integrate with the shared TravelMate database.

3. Technologies and Tools

The component uses the following technologies and development tools:

Technology	Purpose
Lovable	Application development
React	User interface development
TypeScript	Application logic and type safety
Supabase	Shared database and authentication
React Hook Form	Form management
Zod	Data validation
Radix UI	Interface components
Lucide React	Icons
Vitest	Automated test definitions
GitHub	Source code management

4. System Architecture

The component uses a layered data-access structure.

The main application pages and interface components communicate with the repository layer rather than accessing the database directly.

The repository layer coordinates operations through two principal data-access modules:

* shared-db.ts: Handles package data, destinations and staff authentication.
* shared-records.ts: Handles customers, bookings, groups and group participants.

The application connects to the team’s shared Supabase database. Staff authentication is required for protected administrative operations, while database access is governed by Supabase Row Level Security policies.

Data flow:

Application interface → Repository layer → Shared database modules → Supabase database.

5. Functional Features

5.1 Customer Management

The Customers section supports:

* Viewing customer records.
* Creating new customer records.
* Updating existing customer information.
* Searching for customers using available identifying information.
* Checking for duplicate email addresses.
* Viewing customer details.
* Viewing associated booking and group information where available.

5.2 Package Management

The Packages section supports:

* Viewing available travel packages.
* Creating new packages.
* Updating existing packages.
* Selecting destinations.
* Managing package status.
* Activating and deactivating packages.
* Viewing package departure and capacity information.

Deactivated packages remain available for existing records but cannot be selected for new group creation.

5.3 Group Management

The Groups section supports:

* Creating tour groups.
* Updating group information.
* Selecting packages and departures.
* Assigning customers to groups.
* Removing customers from groups.
* Searching for customers when assigning members.
* Checking group capacity.
* Preventing duplicate member assignments.
* Displaying group status and relevant package information.

5.4 Dashboard

The dashboard provides an overview of key operational information, including:

* Total customers.
* Recently registered customers.
* Active and total packages.
* Active groups.
* Available group seats.
* Recent customer activity.
* Upcoming departures.

5.5 Staff Authentication and Navigation

The application includes staff sign-in and sign-out functionality.

Its navigation supports access to the Dashboard, Customers, Packages and Groups sections, with responsive layouts for desktop and mobile devices.

6. Database Integration

Component 02 uses the team’s shared Supabase database.

The database structures referenced in the implementation include:

Table	Purpose
customers	Customer information
packages	Travel package records
destinations	Available destinations
package_departures	Package departure dates and capacity
bookings	Customer booking information
group_trips	Tour group records
group_participants	Customers assigned to tour groups

The component reads booking information for customer history but does not independently create or modify bookings.

7. Validation and Business Rules

The implementation incorporates several business rules:

1. Customer email addresses must be unique.
2. Protected administrative operations require staff authentication.
3. Inactive packages cannot be used to create new groups.
4. A selected departure must belong to the selected package.
5. Group assignments must respect available capacity.
6. Duplicate customer assignments within a group are prevented.
7. Existing group members must be considered when validating capacity changes.
8. Group and package information is retrieved through the repository and shared database modules.

8. Testing and Verification

Practical testing was carried out using the application after signing in with an administrator account.

The following activities were performed:

Test	Activity	Observed result
1	Administrator sign-in	Successful
2	Create travel packages	Two test packages created
3	Verify package records	New packages visible in Supabase
4	Create customer records	Test customers appeared in the application
5	Verify customer records	Customer database persistence requires further confirmation
6	Create a tour group	Test group created
7	Verify group record	Test group visible in Supabase group_trips
8	Assign customers to a group	Completed in the application
9	Verify participant records	Persistence in group_participants requires separate confirmation

Test package and customer names were marked with the word Test to distinguish them from other project records.

The repository also contains automated test definitions covering duplicate customer emails, group capacity, inactive package restrictions, full-group assignments, staff authentication and live package names. Their execution results have not been independently confirmed in this report.

9. Outstanding Issue and Recommendations

During practical verification, newly created customer records appeared in the Component 02 application but their corresponding records could not be confirmed in the shared Supabase customers table.

This requires further investigation to establish whether the issue relates to database insertion, application state, database policies or the project configuration.

The following actions are recommended:

* Confirm that newly created customers persist in the shared customers table.
* Verify that group participant assignments persist in group_participants.
* Confirm that records remain visible after refreshing the application.
* Review the relevant Supabase Row Level Security policies.
* Ensure that the customer form fields correspond with the fields supported by the shared database.
* Consider using a direct customer ID relationship for group participants instead of relying solely on email matching.

10. Conclusion

Component 02 has implemented the principal customer, package and group management functions required for the TravelMate integrated travel booking and tour management system.

The component includes administrative authentication, a structured data-access layer, shared Supabase integration, customer management, package management, group management, validation rules and dashboard functionality.

Practical testing confirmed successful administrator access, creation of two packages with records visible in the shared database, and creation of a test group with its record visible in the group_trips table.

Customer database persistence and group participant persistence remain outstanding verification items.

Overall, Component 02 has achieved substantial implementation progress and is ready for final data-persistence checks and documentation review before formal submission.
