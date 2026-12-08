"""
Component 9 – TravelMate – build_itinerary.py
================================================

Pure standard-library implementation of the itinerary builder used by
Workflow 2 (`02-build-itinerary.json`).

Two ways to run:

1) Inside an n8n Python (Native) Code node
   ---------------------------------------
   Workflow 2 embeds this file (everything above the "CLI-BEGIN" marker)
   followed by one line: `return run(_items)`. n8n supplies `_items`;
   `run(items)` returns the list of items for the next node. The task
   runner must allow the import with N8N_RUNNERS_STDLIB_ALLOW=datetime.
   scripts/validate_setup.py --repo . checks that Workflow 2 still
   matches this file.

2) As a standalone CLI (for offline testing)
   ----------------------------------------
       python scripts/build_itinerary.py input.json > output.json

   Where `input.json` is the JSON array returned by Workflow 1.

Input shape (per item, either {'json': {...}} or a plain dict):
    booking {
        id, booking_ref, customer_id, package_id, departure_id,
        group_trip_id, travel_start_date, travel_end_date,
        number_of_travellers, outstanding_information, status,
        customers:     {id, full_name, email, phone} | null,
        packages:      {id, name, duration_days, accommodation_details,
                        included_activities,
                        destinations: {id, name, country} | null} | null,
        reservations:  [ {id, service_required, status,
                          suppliers: {id, name, category,
                                      services_offered} | null} ],
        itineraries:   [ {id} ]
    }

Output shape (per booking):
    {
      booking_id, booking_ref, group_trip_id, destination_id,
      travel_start_date, travel_end_date, accommodation,
      transport_information, tour_guide_supplier_id,
      tour_guide_details, important_instructions, version,
      days: [ {day_number, day_date, title, activities,
               accommodation, transport_notes} ],
      preparation_items: [ {item_type, description} ],
      customer_email, customer_name
    }
"""

from datetime import date, timedelta


# ---------------------------------------------------------------------------
# Small helpers
# ---------------------------------------------------------------------------

def parse_date(value):
    """Return a date from an ISO date/datetime string, else None."""
    if not value:
        return None
    try:
        return date.fromisoformat(str(value)[:10])
    except (ValueError, TypeError):
        return None


def as_list(value):
    """Normalise a PostgREST embed that can be null, dict or list."""
    if value is None:
        return []
    if isinstance(value, list):
        return value
    return [value]


def as_obj(value):
    """Normalise a PostgREST embed that can be null or dict."""
    if isinstance(value, dict):
        return value
    if isinstance(value, list) and value:
        return value[0]
    return {}


# ---------------------------------------------------------------------------
# Day plan
# ---------------------------------------------------------------------------

def build_days(start, end, accommodation, transport_by_day, activities):
    """Return one dict per travel day, inclusive of start and end."""
    if not start or not end or end < start:
        return []

    n = (end - start).days + 1
    days = []
    for i in range(n):
        current = start + timedelta(days=i)
        if i == 0:
            title = "Arrival"
            body = "Arrival, hotel check-in and welcome briefing."
        elif i == n - 1:
            title = "Departure"
            body = "Check-out and departure transfer."
        else:
            title = "Day %d" % (i + 1)
            body = activities or "Free day / activity per package programme."

        days.append({
            "day_number": i + 1,
            "day_date": current.isoformat(),
            "title": title,
            "activities": body,
            "accommodation": accommodation,
            "transport_notes": transport_by_day.get(i + 1),
        })
    return days


# ---------------------------------------------------------------------------
# Reservations -> transport text + tour guide
# ---------------------------------------------------------------------------

def reservation_transport(reservations):
    """Return (transport_by_day: dict, transport_text: str|None)."""
    by_day = {}
    parts = []
    for r in reservations or []:
        supplier = as_obj(r.get("suppliers"))
        category = (supplier.get("category") or "").lower()
        service = (r.get("service_required") or "").lower()
        supplier_name = supplier.get("name") or ""

        is_transport = (
            category == "transport"
            or "transfer" in service
            or "pickup" in service
        )
        if not is_transport:
            continue

        line = service + (" via " + supplier_name if supplier_name else "")
        by_day[1] = (by_day[1] + "; " + line) if by_day.get(1) else line
        parts.append(line)

    return by_day, ("; ".join(parts) if parts else None)


def tour_guide(reservations):
    """Return (supplier_id, supplier_name) of the first Tour Guide supplier."""
    for r in reservations or []:
        supplier = as_obj(r.get("suppliers"))
        if (supplier.get("category") or "").lower() == "tour guide":
            return supplier.get("id"), supplier.get("name")
    return None, None


# ---------------------------------------------------------------------------
# Preparation items
# ---------------------------------------------------------------------------

# These are the exact values allowed by the CHECK constraint on
# preparation_items.item_type in schema.sql.
PREP_TYPES = {
    "Missing Registration Information",
    "Outstanding Documents",
    "Unconfirmed Reservation",
    "Incomplete Travel Instructions",
    "Other",
}

UNCONFIRMED_RESERVATION_STATUSES = {
    "Not Requested",
    "Requested",
    "Awaiting Confirmation",
    "Rejected",
}


def preparation_items(booking, reservations):
    """Return the preparation_items rows for one booking."""
    rows = []
    customer = as_obj(booking.get("customers"))

    if not customer.get("email"):
        rows.append({
            "item_type": "Other",
            "description": "Customer email missing - unable to send itinerary.",
        })
    if not customer.get("phone"):
        rows.append({
            "item_type": "Other",
            "description": "Customer phone missing.",
        })
    if booking.get("outstanding_information"):
        rows.append({
            "item_type": "Incomplete Travel Instructions",
            "description": str(booking["outstanding_information"]),
        })

    for r in reservations or []:
        status = r.get("status")
        if status not in UNCONFIRMED_RESERVATION_STATUSES:
            continue
        supplier = as_obj(r.get("suppliers"))
        supplier_name = supplier.get("name") or "Supplier"
        service = r.get("service_required") or "Service"
        rows.append({
            "item_type": "Unconfirmed Reservation",
            "description": "%s with %s is %s." % (service, supplier_name, status),
        })

    # Defence-in-depth: never emit an invalid item_type.
    return [r for r in rows if r["item_type"] in PREP_TYPES]


# ---------------------------------------------------------------------------
# Per-booking transform
# ---------------------------------------------------------------------------

def transform_booking(booking):
    """Return the itinerary payload for one booking, or None to skip it."""
    if not booking or not booking.get("id"):
        return None

    # Already has an itinerary? Skip (Workflow 3 would merge-update it, but
    # we don't want to re-emit days / prep items for it).
    existing = as_list(booking.get("itineraries"))
    if existing:
        return None

    start = parse_date(booking.get("travel_start_date"))
    if start is None:
        # No travel start -> cannot build days. Skip.
        return None
    end = parse_date(booking.get("travel_end_date"))

    package = as_obj(booking.get("packages"))
    destination = as_obj(package.get("destinations"))

    accommodation = package.get("accommodation_details") or None
    activities = package.get("included_activities") or None

    reservations = as_list(booking.get("reservations"))
    transport_by_day, transport_text = reservation_transport(reservations)
    guide_id, guide_name = tour_guide(reservations)

    days = build_days(start, end, accommodation, transport_by_day, activities)

    customer = as_obj(booking.get("customers"))

    return {
        "booking_id": booking["id"],
        "booking_ref": booking.get("booking_ref"),
        "group_trip_id": booking.get("group_trip_id"),
        "destination_id": destination.get("id"),
        "travel_start_date": start.isoformat(),
        "travel_end_date": end.isoformat() if end else None,
        "accommodation": accommodation,
        "transport_information": transport_text,
        "tour_guide_supplier_id": guide_id,
        "tour_guide_details": ("Guide: " + guide_name) if guide_name else None,
        "important_instructions": (
            "Carry a valid passport. Confirm all reservations before departure."
        ),
        "version": 1,
        "days": days,
        "preparation_items": preparation_items(booking, reservations),
        "customer_email": customer.get("email"),
        "customer_name": customer.get("full_name"),
    }


# ---------------------------------------------------------------------------
# Batch entry point (used by both CLI and n8n)
# ---------------------------------------------------------------------------

def run(items):
    """Turn n8n items into itinerary payload items. Skips what cannot be built."""
    out = []
    for item in items:
        raw = item.get("json") if isinstance(item, dict) and "json" in item else item
        payload = transform_booking(raw)
        if payload is None:
            continue
        out.append({"json": payload})
    return out


# >>> CLI-BEGIN (everything below is excluded from the n8n node)
# ---------------------------------------------------------------------------
# CLI (for offline testing)
# ---------------------------------------------------------------------------

def _cli(argv):
    import argparse
    import json
    import sys

    parser = argparse.ArgumentParser(
        description="Build TravelMate itineraries from a JSON array of bookings."
    )
    parser.add_argument("input", help="Path to a JSON array of booking objects")
    parser.add_argument(
        "--indent", type=int, default=2, help="JSON indent (default 2)"
    )
    args = parser.parse_args(argv)

    with open(args.input, "r", encoding="utf-8") as fh:
        data = json.load(fh)

    if isinstance(data, dict):
        # allow {"data": [...]} from a raw Supabase response
        data = data.get("data", [data])
    if not isinstance(data, list):
        print("Error: input must be a JSON array.", file=sys.stderr)
        return 2

    result = run(data)
    json.dump(result, sys.stdout, indent=args.indent, default=str)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    import sys
    sys.exit(_cli(sys.argv[1:]))

# ---------------------------------------------------------------------------
# n8n entry point
# ---------------------------------------------------------------------------
# Workflow 2 appends exactly one line after the code above (this CLI block
# is not embedded):
#
#   return run(_items)
#
# Do not paste the CLI block into n8n: it calls sys.exit().
# ---------------------------------------------------------------------------
# <<< CLI-END