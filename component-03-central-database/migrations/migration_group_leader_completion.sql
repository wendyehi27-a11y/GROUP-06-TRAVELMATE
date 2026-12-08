-- =====================================================================
-- TravelMate (Group 06) - migration for the LIVE Supabase project
-- Component 3: Central Database (owner: Aminat Ajagbe)
-- GitHub issue #4: group-leader registration and document completion
--
-- Adds two fields to group_trips so Component 2 can show the group leader's
-- registration and document status, even when the leader is not listed
-- as a participant:
--   * leader_registration_complete  boolean, not null, default false
--   * leader_documents_complete     boolean, not null, default false
--
-- Safe:
--   * only adds columns (nothing is dropped, renamed or rewritten)
--   * existing group trips stay valid; new fields default to false
--   * participant fields on group_participants are unchanged
--   * if the leader is also a participant in the same group, the leader's
--     existing participant values are copied across once, so both match
--   * group_trips has no webhooks, so no emails or alerts are sent
--   * safe to run more than once; runs as one transaction
-- Already included in schema.sql, so a fresh build does not need this file.
-- =====================================================================

begin;

alter table group_trips
  add column if not exists leader_registration_complete boolean not null default false,
  add column if not exists leader_documents_complete    boolean not null default false;

-- Start the leader fields from the leader's own participant row, where one exists
update group_trips g
   set leader_registration_complete = p.registration_complete,
       leader_documents_complete    = p.documents_complete
  from group_participants p
 where p.group_trip_id = g.id
   and p.customer_id   = g.group_leader_id
   and (g.leader_registration_complete is distinct from p.registration_complete
        or g.leader_documents_complete is distinct from p.documents_complete);

commit;

-- Check (read-only):
-- select group_ref, group_name, leader_registration_complete, leader_documents_complete from group_trips;
