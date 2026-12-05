-- Daily Expenses: Supabase schema
-- Run once in Supabase → SQL Editor → New query → paste → Run.

create table if not exists public.expenses (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  spent_on    date not null,                         -- the day it counts towards (your local date)
  spent_at    timestamptz not null default now(),    -- exact time it was added
  item        text not null check (char_length(item) between 1 and 80),
  amount      numeric(12,2) not null check (amount > 0),
  created_at  timestamptz not null default now()
);

create index if not exists expenses_user_day_idx on public.expenses (user_id, spent_on);

-- Newer Supabase projects don't give the API roles access to tables made in SQL,
-- so grant it to signed-in users here. RLS below still limits them to their own rows.
revoke all on public.expenses from anon;
grant select, insert, update, delete on public.expenses to authenticated;

-- Row Level Security: every user sees and changes only their own rows.
alter table public.expenses enable row level security;

drop policy if exists "read own"   on public.expenses;
drop policy if exists "insert own" on public.expenses;
drop policy if exists "update own" on public.expenses;
drop policy if exists "delete own" on public.expenses;

create policy "read own"   on public.expenses for select to authenticated using ((select auth.uid()) = user_id);
create policy "insert own" on public.expenses for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "update own" on public.expenses for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "delete own" on public.expenses for delete to authenticated using ((select auth.uid()) = user_id);

-- Monthly totals for the month tabs. security_invoker makes the view obey the RLS above.
create or replace view public.expense_months
with (security_invoker = true) as
select to_char(spent_on, 'YYYY-MM') as month,
       sum(amount)                  as total,
       count(*)                     as items
from public.expenses
group by 1;

revoke all on public.expense_months from anon;
grant select on public.expense_months to authenticated;
