# Setup and Configuration

## 1. Prerequisites

- Docker Desktop (or a Docker host) for n8n.
- n8n **v1.60+** (needed for the Python task runner).
- A Supabase project that has **already run `schema.sql` then `seed.sql`**.
- Python 3.10+ on the machine running the n8n task runner.
- No third-party Python packages are required (`datetime`, `re` only).

## 2. Supabase configuration

1. Supabase Studio → **Project settings → API**. Copy:
   - `Project URL` → set as env `SUPABASE_URL`.
   - `service_role` key → **keep secret**, used only in n8n's header credential.
2. Do **not** commit the service-role key, and do **not** put it in any frontend.
3. Optional: run `database/component_9_seed.sql` **after reviewing it** to
   load Component 9 demo data (see section 4).

## 3. n8n configuration

### 3.1 Environment variables

In `docker-compose.yml` (or `.env`) set:
