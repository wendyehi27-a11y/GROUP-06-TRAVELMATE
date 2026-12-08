# Setup and Configuration

> **Author:** Ani Ugwumsinachi · **Group:** 06 · **Component:** 9 of 12

## 1. Prerequisites

- Docker Desktop (or a Docker host) for n8n and the external task runner.
- An n8n version that supports the **Python (Native)** Code node and external
  task runners (tested on v`2.40.7`).
- A Supabase project that has **already run `schema.sql` then `seed.sql`**.
- No third-party Python packages. WF2 imports only `datetime`.

## 2. Supabase configuration

1. Supabase Studio → **Project settings → API**. Copy:
   - the **Project URL** → set as the `SUPABASE_URL` environment variable
     (no trailing slash);
   - the **service-role / secret key** → keep it secret; it goes only into n8n's credential store.
2. Never commit the key, never put it in a frontend, and never paste it into
   documentation or a workflow export.
3. Optional: review and run `database/component_9_seed.sql` to load demo data (section 5).

## 3. n8n configuration

### 3.1 Environment variables

| Variable | Service | Purpose |
|---|---|---|
| `SUPABASE_URL` | n8n | Used by the HTTP Request nodes, e.g. `https://<project-ref>.supabase.co` |
| `N8N_RUNNERS_ENABLED=true` | n8n | Enables task runners (older n8n versions) |
| `N8N_RUNNERS_MODE=external` | n8n | Runs Code nodes in the external runner |
| `N8N_RUNNERS_BROKER_LISTEN_ADDRESS=0.0.0.0` | n8n | Lets the runner container reach the broker |
| `N8N_RUNNERS_AUTH_TOKEN` | n8n and runner | Must be identical in both services |
| `N8N_RUNNERS_TASK_BROKER_URI=http://n8n:5679` | runner | Where the runner connects |
| `N8N_RUNNERS_STDLIB_ALLOW=datetime` | runner | Allows the standard-library import used by WF2 |
| `GENERIC_TIMEZONE=Africa/Lagos` | n8n | Workflow timezone (recommended) |
| `N8N_BLOCK_ENV_ACCESS_IN_NODE=false` | n8n | Only if your n8n version blocks `$env` in expressions |

Check the exact names against the n8n task-runner documentation for your version.
Put secrets in a gitignored `.env` file, not in `docker-compose.yml`.

### 3.2 Supabase credential

In n8n → **Credentials → New → Custom Auth**, name it `Supabase Service Role`:

```json
{
  "headers": {
    "Authorization": "Bearer <service_role_key>",
    "apikey": "<service_role_key>"
  }
}
```

If your project uses the new `sb_secret_…` keys, send the key **only** in the
`apikey` header (remove the `Authorization` line); these keys are not JWTs.

### 3.3 Import the workflows

1. Import `workflows/02` to `workflows/05` first, then `workflows/01`.
2. In every HTTP Request node, select the `Supabase Service Role` credential.
3. Open each of WF2 to WF5 and note its ID from the URL (`/workflow/<ID>`).
4. In WF1, open the four **Run WF…** nodes and set each to the matching workflow
   (replace `REPLACE_WITH_WF2_ID` … `REPLACE_WITH_WF5_ID`).
5. In WF2, confirm the Code node language is **Python (Native)**.
6. Save all workflows.

## 4. Pre-flight check

```bash
python scripts/validate_setup.py --repo . --env-file .env
```

The script is offline and never prints secret values. Fix every `FAIL` line.

## 5. Demo data and verification

1. Review and run `database/component_9_seed.sql` in the Supabase SQL editor.
2. Run `database/component_9_verify.sql` and record the `to_build` count.
3. Execute **WF1** in n8n. It runs through to WF5.
4. Run `database/component_9_verify.sql` again and compare with the expected results in `README.md`.
