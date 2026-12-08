F# TravelMate Component 04: Travel Market Research Dashboard

## Project links

- **Component 04 repository and README:** [wander-data-compass on GitHub](https://github.com/wendyehi27-a11y/wander-data-compass)
- **Published dashboard:** [TravelMate Component 04](https://travelmate-component-4.lovable.app)
- **Lovable project:** [Open the Component 04 project](https://lovable.dev/projects/8cc7a4f2-840d-4c78-84d4-6b0711f889fe)
- **Shared Supabase project:** [Open the TravelMate project](https://supabase.com/dashboard/project/bozgjvmfpucogxllohef) (team access required)

## Project information

- **Project:** TravelMate – Integrated Travel Booking and Tour Management System
- **Component:** 04 – Travel Market Research and Web Scraping
- **Developer:** Wendy Ehi
- **Dashboard:** Lovable, React and TypeScript
- **Automation:** n8n
- **Data store:** Shared TravelMate Supabase project
- **Report date:** 8 December 2026

## 1. Purpose and objectives

Component 04 provides a dashboard for collecting, organising and analysing publicly advertised travel information. It supports research into destinations, attractions and experiences, travel packages, accommodation, source websites and collection activity.

The dashboard presents available market coverage through searchable listings and analytics. It is a research tool; customer management, bookings and tour-group functions belong to other TravelMate components.

## 2. Application features

The dashboard includes an overview and research pages for destinations, attractions and experiences, travel packages, accommodation, sources and data collection. Analytics show available destination, experience-category, package-type and price-range information.

The Data Collection page displays records saved by the existing n8n pipeline and groups them by source website. It shows the latest collection date. Run-level execution history is shown as unavailable because the shared database does not store n8n execution records.

The interface reads saved research data. Scraping occurs in n8n, outside the browser application.

## 3. Technology and data flow

| Part | Technology or resource | Role |
|---|---|---|
| Dashboard | Lovable, React and TypeScript | User interface and research views |
| Automation | n8n workflow, **TravelMate C4 - Market Research Pipeline** | Collects listings from configured public travel websites |
| Stored records | Supabase table `public.scraped_listings` | Stores collected research listings |
| Dashboard data | Existing `v_research_*` views | Supplies records and aggregate data to the dashboard |
| Source control | GitHub `main` branch | Stores the Component 04 source and README |

**Data path:** Source websites → n8n pipeline → Supabase `public.scraped_listings` → existing research views → Component 04 dashboard.

The dashboard uses read-only queries through the existing research views. It does not contain a service-role key or perform data collection.

## 4. Configured research sources

- [Abtech Tourism packages](https://abtechtourism.com/packages)
- [Diamonds and Pearls Travels – Qatar on a Budget](https://dandptravels.com/tour/qatar-on-a-budget/)

Source URLs and collection dates are retained with research records where supplied. Advertised prices and availability can change, so saved records should be treated as dated observations, not guaranteed current offers.

## 5. Supabase integration

Component 04 reads from the existing views:

`v_research_summary`, `v_research_listings`, `v_research_common_experiences`, `v_research_experience_categories`, `v_research_accommodation_trends`, `v_research_collection_timeline` and `v_research_price_ranges`.

The browser client uses the project’s public publishable key and read-only queries. The existing `travelmate_public_read_scraped_listings` policy permits public anonymous reads of `public.scraped_listings`; the security-invoker views use this policy.

No database schema changes were made for the dashboard connection. Service-role keys and other secrets must not be added to frontend code.

## 6. Data snapshot

At the latest dashboard check on 8 December 2026, the Data Collection page showed:

- **13 pipeline records**
- **2 reporting sources:** Abtech Tourism and Diamonds and Pearls Travels
- **Abtech Tourism:** 12 records
- **Diamonds and Pearls Travels:** 1 record
- **Latest collection date shown:** 8 December 2026

These are saved-record counts, not n8n execution counts. The dashboard reads current research-view data, so totals may change after later collections or data updates.

## 7. Workflow status and verification

The existing n8n workflow is named **TravelMate C4 - Market Research Pipeline**. Its manual Execute trigger is now connected to both source branches: Abtech Tourism and Diamonds and Pearls Travels.

The Diamonds and Pearls branch was run step by step through its **Update a row** step. It completed successfully with one item. The entire workflow was not run together because the Abtech branch’s **Create a row** step has been observed inserting records already marked as duplicates.

The duplicate issue remains unresolved: duplicate flags are present in saved output, but the Abtech Create step does not prevent repeat inserts. A workflow-only check is still needed. The Supabase schema has been left untouched. No recurring schedule is enabled.

## 8. Limitations and recommendations

- The shared database has no n8n execution-history table. The dashboard cannot report each run’s status, duration, errors or record counts.
- The database has no report-storage table; generated research reports are not saved as database records.
- Package and accommodation field counts do not represent separate package and hotel inventories. The shared views do not reliably distinguish nightly accommodation rates from package prices.
- Duplicate or incomplete records may affect the results. Review source attribution, destination and price fields, and duplicate matches before using the figures for decisions.
- The Abtech branch needs a workflow-only duplicate guard before repeat or scheduled runs are safe.
- Recheck advertised prices and availability at the source before making customer-facing claims.

## 9. Conclusion

Component 04 presents TravelMate market-research data through a Lovable dashboard connected to existing Supabase research views. The current collection view shows output from two configured sources. Both source branches are connected to the n8n manual trigger, and the Diamonds and Pearls update step has been verified. Duplicate handling remains a limitation in the Abtech Create step, so the complete workflow should not be run on a recurring schedule until that guard is implemented.
