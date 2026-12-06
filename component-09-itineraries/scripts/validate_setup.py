"""
Component 9 – TravelMate – validate_setup.py
=============================================

Safe, offline pre-flight check. Never connects to Supabase, never modifies
any files.

Checks, in order:

1. Required environment variables are set (SUPABASE_URL).
2. Recommended environment variables are set (N8N_RUNNERS_ENABLED).
3. With --repo: the five workflow JSON files exist and parse as JSON.

Usage:
    python scripts/validate_setup.py
    python scripts/validate_setup.py --repo .
    python scripts/validate_setup.py --repo component-9-travel-itinerary-management

Exit codes:
    0 – all checks pass (warnings do not fail the run)
    1 – a required check failed
    2 – usage / IO error (missing --repo directory, unreadable file, etc.)
"""

import argparse
import json
import os
import sys
from pathlib import Path


REQUIRED_ENV = ["SUPABASE_URL"]
RECOMMENDED_ENV = ["N8N_RUNNERS_ENABLED"]

WORKFLOW_FILES = [
    "workflows/01-get-confirmed-bookings.json",
    "workflows/02-build-itinerary.json",
    "workflows/03-create-itinerary.json",
    "workflows/04-create-itinerary-days.json",
    "workflows/05-create-preparation-items.json",
]


# ---------------------------------------------------------------------------
# Env checks
# ---------------------------------------------------------------------------

def check_env():
    failures = 0
    warnings = 0

    for name in REQUIRED_ENV:
        value = os.environ.get(name, "").strip()
        if not value:
            print("FAIL: %s is not set." % name)
            failures += 1
            continue
        if not value.startswith("https://") or not value.endswith(".supabase.co"):
            print(
                "FAIL: %s does not look like a Supabase URL. "
                "Expected: https://<project>.supabase.co" % name
            )
            failures += 1
        else:
            print("OK: %s = %s" % (name, value))

    for name in RECOMMENDED_ENV:
        value = os.environ.get(name, "").strip()
        if not value:
            print("WARN: %s is not set (Python Code nodes may not run)." % name)
            warnings += 1
        else:
            print("OK: %s = %s" % (name, value))

    return failures, warnings


# ---------------------------------------------------------------------------
# Repo checks
# ---------------------------------------------------------------------------

def check_repo(root):
    root = Path(root).expanduser().resolve()
    if not root.is_dir():
        print("FAIL: --repo path is not a directory: %s" % root)
        return 1

    failures = 0
    for rel in WORKFLOW_FILES:
        path = root / rel
        if not path.is_file():
            print("FAIL: missing workflow file: %s" % rel)
            failures += 1
            continue
        try:
            with path.open("r", encoding="utf-8") as fh:
                json.load(fh)
        except (OSError, ValueError) as exc:
            print("FAIL: %s is not valid JSON (%s)" % (rel, exc))
            failures += 1
            continue
        print("OK: %s" % rel)

    # Non-fatal sanity: the seed script and Python builder are present.
    for rel in (
        "database/component_9_seed.sql",
        "database/component_9_verify.sql",
        "scripts/build_itinerary.py",
    ):
        path = root / rel
        if path.is_file():
            print("OK: %s" % rel)
        else:
            print("WARN: optional file not found: %s" % rel)

    return failures


# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------

def main(argv):
    parser = argparse.ArgumentParser(
        description="Validate Component 9 setup (offline; no network calls)."
    )
    parser.add_argument(
        "--repo",
        metavar="PATH",
        help="Also validate the workflow JSON files under this path.",
    )
    args = parser.parse_args(argv)

    failures = 0
    warnings = 0

    print("== Environment ==")
    env_fail, env_warn = check_env()
    failures += env_fail
    warnings += env_warn

    if args.repo:
        print()
        print("== Repository files ==")
        repo_fail = check_repo(args.repo)
        failures += repo_fail

    print()
    if failures:
        print("RESULT: %d failure(s), %d warning(s). Fix the FAIL lines above."
              % (failures, warnings))
        return 1

    print("RESULT: OK (%d warning(s))." % warnings)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))