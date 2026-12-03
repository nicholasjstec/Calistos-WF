-- Catering tips: prep staff sit out of the daily tip pool and share a weekly catering pool instead.
-- Run this once in the Supabase SQL editor. Safe to re-run.

-- Each shift's cut of its week's catering pool (regular tips stay in pay.tips).
alter table public.pay add column if not exists catering_tips numeric not null default 0;

-- One catering tip amount per day. The days of a pay week add up to that week's pool.
create table if not exists public.catering_tips (
  tip_date    date primary key,
  amount      numeric not null default 0 check (amount >= 0),
  updated_at  timestamptz not null default now()
);

-- "Manager" in this app means profiles.access = 'employer'. Reuses the helper from the documents migration
-- if it exists, otherwise defines its own so this file can run on its own.
create or replace function public.catering_tips_is_manager()
returns boolean
language sql stable security definer
set search_path = public
as $$
  select exists (select 1 from public.profiles where id = auth.uid() and access = 'employer');
$$;

alter table public.catering_tips enable row level security;

drop policy if exists catering_tips_select on public.catering_tips;
create policy catering_tips_select on public.catering_tips for select to authenticated
  using (public.catering_tips_is_manager());

drop policy if exists catering_tips_insert on public.catering_tips;
create policy catering_tips_insert on public.catering_tips for insert to authenticated
  with check (public.catering_tips_is_manager());

drop policy if exists catering_tips_update on public.catering_tips;
create policy catering_tips_update on public.catering_tips for update to authenticated
  using (public.catering_tips_is_manager()) with check (public.catering_tips_is_manager());

drop policy if exists catering_tips_delete on public.catering_tips;
create policy catering_tips_delete on public.catering_tips for delete to authenticated
  using (public.catering_tips_is_manager());
