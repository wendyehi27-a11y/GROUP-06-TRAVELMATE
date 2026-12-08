# Changelog

All notable changes to Component 9 (Travel Itinerary Management) are documented here.

## [1.0.0] - YYYY-MM-DD

### Added
- `workflows/` — Five n8n workflows: get confirmed bookings, build itinerary, create itinerary, create itinerary days, and create preparation items.
- `scripts/build_itinerary.py` — Python itinerary and preparation-item generation (standard library only).
- `scripts/validate_setup.py` — Setup validation script.
- `database/component_9_seed.sql` — Simulated demo bookings (A, B and C) to test itinerary generation without modifying the existing `seed.sql` data.
- `database/component_9_verify.sql` — Read-only verification script that checks for orphaned records, duplicates and day-count sanity.
- `docs/` — Architecture, database, setup and configuration, workflow, and testing and troubleshooting documentation.
- `README.md` — Setup, run and verification guide.
- `.gitignore` — Excludes secrets, n8n local data, Python caches and editor files.

### Changed
- "Workflows chained: WF1 now calls WF2–WF5 via Execute Workflow nodes; WF3–WF5 fixed to POST and to pass itinerary ids, days and preparation items between workflows."