"""
Component 9 – TravelMate – validate_setup.py
=============================================

Safe, offline pre-flight check. Never connects to Supabase, never modifies
any files, never prints secret values.

Checks, in order:

1. Environment variables (read from this shell, or from --env-file):
   - SUPABASE_URL is set, well-formed and has no trailing slash.
   - N8N_RUNNERS_MODE, N8N_RUNNERS_AUTH_TOKEN, N8N_RUNNERS_STDLIB_ALLOW and
     N8N_RUNNERS_ENABLED are present and sensible (warnings).
2. With --repo:
   - the five workflow JSON files exist, parse, and look like n8n exports;
   - no workflow contains what looks like a Supabase key;
   - Workflow 1 contains the four Execute Workflow nodes;
   - Workflow 2 embeds scripts/build_itinerary.py unchanged;
   - the Python script compiles; seed/verify SQL files are present.

NOTE: n8n reads its environment from the Docker Compose services, not from
your host shell. Either export the same values before running this script,
or point --env-file at the .env file that Docker Compose uses.

Usage:
    python scripts/validate_setup.py
    python scripts/validate_setup.py --repo .
    python scripts/validate_setup.py --repo . --env-file .env

Exit codes:
    0 – all checks pass (warnings do not fail the run)
    1 – a required check failed
    2 – usage / IO error (missing --repo directory, unreadable file, etc.)
"""

import argparse
import json
import os
import re
import sys
from pathlib import Path


WORKFLOW_FILES = [
    "workflows/01-get-confirmed-bookings.json",
    "workflows/02-build-itinerary.json",
    "workflows/03-create-itinerary.json",
    "workflows/04-create-itinerary-days.json",
    "workflows/05-create-preparation-items.json",
]

CLI_MARKER = "# >>> CLI-BEGIN"
ENTRY_LINE = "return run(_items)"

# Patterns that suggest a Supabase key was pasted into a workflow export.
SECRET_PATTERNS = [
    re.compile(r"eyJ[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}\."),  # JWT
    re.compile(r"sb_secret_[A-Za-z0-9_-]{10,}"),
]


# ---------------------------------------------------------------------------
# Env checks
# ---------------------------------------------------------------------------

def load_env_file(path):
    """Parse simple KEY=VALUE lines. Returns a dict. Raises OSError."""
    values = {}
    with open(path, "r", encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            key = key.strip()
            if key.startswith("export "):
                key = key[len("export "):].strip()
            values[key] = value.strip().strip('"').strip("'")
    return values


def check_env(env):
    failures = 0
    warnings = 0

    # --- SUPABASE_URL (required) -------------------------------------
    url = env.get("SUPABASE_URL", "").strip()
    if not url:
        print("FAIL: SUPABASE_URL is not set.")
        failures += 1
    elif not (url.startswith("https://") or url.startswith("http://")):
        print("FAIL: SUPABASE_URL must start with https:// (or http:// for local).")
        failures += 1
    elif url.endswith("/"):
        print("FAIL: SUPABASE_URL must not end with '/' "
              "(the workflows append /rest/v1/...).")
        failures += 1
    else:
        print("OK: SUPABASE_URL = %s" % url)
        if not url.endswith(".supabase.co"):
            print("WARN: SUPABASE_URL is not a *.supabase.co address "
                  "(fine for self-hosted or local Supabase).")
            warnings += 1

    # --- Task runner settings ---------------------------------------
    mode = env.get("N8N_RUNNERS_MODE", "").strip()
    if not mode:
        print("WARN: N8N_RUNNERS_MODE is not set (expected: external).")
        warnings += 1
    elif mode != "external":
        print("FAIL: N8N_RUNNERS_MODE is '%s' (expected: external)." % mode)
        failures += 1
    else:
        print("OK: N8N_RUNNERS_MODE = external")

    if not env.get("N8N_RUNNERS_AUTH_TOKEN", "").strip():
        print("WARN: N8N_RUNNERS_AUTH_TOKEN is not set "
              "(must match in the n8n and runner services).")
        warnings += 1
    else:
        print("OK: N8N_RUNNERS_AUTH_TOKEN is set (value hidden)")

    allow = [x.strip() for x in env.get("N8N_RUNNERS_STDLIB_ALLOW", "").split(",")]
    if "datetime" not in allow and "*" not in allow:
        print("WARN: N8N_RUNNERS_STDLIB_ALLOW does not include 'datetime' "
              "(Workflow 2 imports it and the runner may block it).")
        warnings += 1
    else:
        print("OK: N8N_RUNNERS_STDLIB_ALLOW allows datetime")

    if not env.get("N8N_RUNNERS_ENABLED", "").strip():
        print("WARN: N8N_RUNNERS_ENABLED is not set "
              "(required on older n8n versions).")
        warnings += 1
    else:
        print("OK: N8N_RUNNERS_ENABLED = %s" % env["N8N_RUNNERS_ENABLED"])

    return failures, warnings


# ---------------------------------------------------------------------------
# Repo checks
# ---------------------------------------------------------------------------

def embeddable_script(source):
    """The part of build_itinerary.py that Workflow 2 embeds."""
    cut = source.find(CLI_MARKER)
    body = source if cut == -1 else source[:cut]
    return body.rstrip() + "\n\n" + ENTRY_LINE


def normalise(text):
    return text.replace("\r\n", "\n").strip()


def check_workflows(root):
    failures = 0
    warnings = 0
    loaded = {}

    for rel in WORKFLOW_FILES:
        path = root / rel
        if not path.is_file():
            print("FAIL: missing workflow file: %s" % rel)
            failures += 1
            continue
        try:
            text = path.read_text(encoding="utf-8")
            data = json.loads(text)
        except (OSError, ValueError) as exc:
            print("FAIL: %s is not valid JSON (%s)" % (rel, exc))
            failures += 1
            continue

        if not isinstance(data, dict) or not isinstance(data.get("nodes"), list) \
                or not isinstance(data.get("connections"), dict):
            print("FAIL: %s does not look like an n8n workflow export." % rel)
            failures += 1
            continue

        if any(p.search(text) for p in SECRET_PATTERNS):
            print("FAIL: %s appears to contain a Supabase key. Remove it "
                  "and rotate the key." % rel)
            failures += 1
            continue

        loaded[rel] = data
        print("OK: %s" % rel)

    # Workflow 1 must call the four child workflows.
    wf1 = loaded.get(WORKFLOW_FILES[0])
    if wf1 is not None:
        calls = [n for n in wf1["nodes"]
                 if n.get("type") == "n8n-nodes-base.executeWorkflow"]
        if len(calls) != 4:
            print("FAIL: Workflow 1 has %d Execute Workflow node(s), expected 4."
                  % len(calls))
            failures += 1
        else:
            print("OK: Workflow 1 calls Workflows 2-5")

    return failures, warnings, loaded


def check_python(root, loaded):
    failures = 0
    warnings = 0

    script_path = root / "scripts" / "build_itinerary.py"
    if not script_path.is_file():
        print("FAIL: missing scripts/build_itinerary.py")
        return 1, 0

    try:
        source = script_path.read_text(encoding="utf-8")
        compile(source, str(script_path), "exec")
    except (OSError, SyntaxError) as exc:
        print("FAIL: scripts/build_itinerary.py does not compile (%s)" % exc)
        return 1, 0
    print("OK: scripts/build_itinerary.py compiles")

    wf2 = loaded.get(WORKFLOW_FILES[1])
    if wf2 is not None:
        node = next((n for n in wf2["nodes"]
                     if n.get("type") == "n8n-nodes-base.code"), None)
        code = (node or {}).get("parameters", {}).get("pythonCode", "")
        if normalise(code) == normalise(embeddable_script(source)):
            print("OK: Workflow 2 matches scripts/build_itinerary.py")
        else:
            print("WARN: Workflow 2's Python node differs from "
                  "scripts/build_itinerary.py. Re-embed the script.")
            warnings += 1

    return failures, warnings


def check_repo(root):
    root = Path(root).expanduser().resolve()
    if not root.is_dir():
        print("FAIL: --repo path is not a directory: %s" % root)
        return None

    failures, warnings, loaded = check_workflows(root)

    py_fail, py_warn = check_python(root, loaded)
    failures += py_fail
    warnings += py_warn

    for rel in ("database/component_9_seed.sql",
                "database/component_9_verify.sql"):
        if (root / rel).is_file():
            print("OK: %s" % rel)
        else:
            print("WARN: optional file not found: %s" % rel)
            warnings += 1

    return failures, warnings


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
        help="Also validate the workflow and script files under this path.",
    )
    parser.add_argument(
        "--env-file",
        metavar="PATH",
        help="Read variables from this .env file instead of the shell.",
    )
    args = parser.parse_args(argv)

    if args.env_file:
        try:
            env = load_env_file(args.env_file)
        except OSError as exc:
            print("Error: cannot read --env-file (%s)" % exc, file=sys.stderr)
            return 2
    else:
        env = dict(os.environ)

    failures = 0
    warnings = 0

    print("== Environment ==")
    env_fail, env_warn = check_env(env)
    failures += env_fail
    warnings += env_warn

    if args.repo:
        print()
        print("== Repository files ==")
        result = check_repo(args.repo)
        if result is None:
            return 2
        failures += result[0]
        warnings += result[1]

    print()
    if failures:
        print("RESULT: %d failure(s), %d warning(s). Fix the FAIL lines above."
              % (failures, warnings))
        return 1

    print("RESULT: OK (%d warning(s))." % warnings)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))