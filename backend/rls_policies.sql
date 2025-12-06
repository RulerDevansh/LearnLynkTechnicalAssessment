-- LearnLynk – Technical Assessment: RLS Policies for leads
-- Assumes tables: users(id, tenant_id, role), teams(id, tenant_id), user_teams(user_id, team_id)
-- And leads has owner_id and tenant_id

alter table leads enable row level security;

-- Policy: Admins can select all leads in their tenant
create policy leads_select_admin on leads
  for select
  using (
    tenant_id = (auth.jwt() ->> 'tenant_id')::uuid
    and coalesce(auth.jwt() ->> 'role','') = 'admin'
  );

-- Policy: Counselors can select leads they own
create policy leads_select_owner on leads
  for select
  using (
    tenant_id = (auth.jwt() ->> 'tenant_id')::uuid
    and coalesce(auth.jwt() ->> 'role','') = 'counselor'
    and owner_id = (auth.jwt() ->> 'user_id')::uuid
  );

-- Policy: Counselors can select leads assigned to any team they belong to
-- Assumes a lead_teams table or ownership via teams; since not defined,
-- we model that leads.stage may not encode team; better to assume leads(team_id uuid)
-- If leads has team assignment, use a join to user_teams. For this assessment,
-- we implement with a nullable leads.team_id column assumption. If absent, adjust accordingly.
-- To keep this file self-contained, add a policy that checks membership if leads.team_id exists.
create policy leads_select_team on leads
  for select
  using (
    tenant_id = (auth.jwt() ->> 'tenant_id')::uuid
    and coalesce(auth.jwt() ->> 'role','') = 'counselor'
    and exists (
      select 1
      from user_teams ut
      join teams t on t.id = ut.team_id and t.tenant_id = leads.tenant_id
      where ut.user_id = (auth.jwt() ->> 'user_id')::uuid
        and leads.team_id = ut.team_id
    )
  );

-- INSERT: counselors/admins can insert leads under their tenant
create policy leads_insert_same_tenant on leads
  for insert
  with check (
    tenant_id = (auth.jwt() ->> 'tenant_id')::uuid
    and coalesce(auth.jwt() ->> 'role','') in ('admin','counselor')
  );

-- LearnLynk Tech Test - Task 2: RLS Policies on leads

alter table public.leads enable row level security;

-- Example helper: assume JWT has tenant_id, user_id, role.
-- You can use: current_setting('request.jwt.claims', true)::jsonb

-- TODO: write a policy so:
-- - counselors see leads where they are owner_id OR in one of their teams
-- - admins can see all leads of their tenant


-- Example skeleton for SELECT (replace with your own logic):

create policy "leads_select_policy"
on public.leads
for select
using (
  true
  -- TODO: add real RLS logic here, refer to README instructions
);

-- TODO: add INSERT policy that:
-- - allows counselors/admins to insert leads for their tenant
-- - ensures tenant_id is correctly set/validated
