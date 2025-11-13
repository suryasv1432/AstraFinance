# Supabase Setup Guide

Follow the steps below to prepare Supabase for the Astra Finance app.

---

## 1. Create a Supabase Project

1. Sign in at [https://supabase.com](https://supabase.com) and open the dashboard.
2. Click **New project**, choose an organization (or create one), and provide a project name.
3. Select a strong database password, pick the nearest region, and click **Create new project**.
4. Wait for the project to finish provisioning (this can take a few minutes).

## 2. Retrieve API Credentials

1. Inside your project, open **Project Settings → API**.
2. Copy the **Project URL** and **anon public** key.
3. Paste them into your local `.env` file:
   ```
   SUPABASE_URL=your-project-url
   SUPABASE_ANON_KEY=your-anon-public-key
   ```

## 3. Apply Database Schema

1. In the Supabase dashboard, go to **SQL Editor**.
2. Create a new query and paste the SQL schema below.
3. Click **Run** to execute. Ensure the script finishes without errors.

```
-- 0. enable uuid extension
create extension if not exists "uuid-ossp";

-- 1. transactions
create table if not exists public.transactions (
  id uuid default uuid_generate_v4() primary key,
  user_id uuid references auth.users(id) not null,
  amount integer not null,
  category_id uuid,
  type text not null,
  date timestamptz default now(),
  note text,
  created_at timestamptz default now()
);

-- 2. categories
create table if not exists public.categories (
  id uuid default uuid_generate_v4() primary key,
  user_id uuid references auth.users(id),
  name text not null,
  icon text,
  color text
);

-- 3. budgets
create table if not exists public.budgets (
  id uuid default uuid_generate_v4() primary key,
  user_id uuid references auth.users(id) not null,
  category_id uuid,
  amount integer not null,
  start_date date not null,
  end_date date not null,
  created_at timestamptz default now()
);

-- 4. ai_messages
create table if not exists public.ai_messages (
  id uuid default uuid_generate_v4() primary key,
  user_id uuid references auth.users(id) not null,
  role text not null,
  content text not null,
  created_at timestamptz default now()
);

-- 5. user_settings
create table if not exists public.user_settings (
  id uuid default uuid_generate_v4() primary key,
  user_id uuid references auth.users(id) not null unique,
  currency text default 'USD',
  locale text default 'en-US',
  theme text default 'system'
);

-- Enable RLS
alter table public.transactions enable row level security;
alter table public.categories enable row level security;
alter table public.budgets enable row level security;
alter table public.ai_messages enable row level security;
alter table public.user_settings enable row level security;

-- RLS Policies
create policy insert_transactions on transactions for insert with check (user_id = auth.uid());
create policy select_transactions on transactions for select using (user_id = auth.uid());
create policy update_transactions on transactions for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy delete_transactions on transactions for delete using (user_id = auth.uid());

create policy categories_select on categories for select using (user_id is null or user_id = auth.uid());
create policy categories_insert on categories for insert with check (user_id = auth.uid());

create policy budgets_insert on budgets for insert with check (user_id = auth.uid());
create policy budgets_select on budgets for select using (user_id = auth.uid());

create policy ai_insert on ai_messages for insert with check(user_id = auth.uid());
create policy ai_select on ai_messages for select using(user_id = auth.uid());

create policy settings_insert on user_settings for insert with check(user_id = auth.uid());
create policy settings_select on user_settings for select using(user_id = auth.uid());

-- Dashboard Views
create or replace view view_monthly_summary as
select
  date_trunc('month', date) as month,
  sum(case when type = 'income' then amount else 0 end) as total_income,
  sum(case when type = 'expense' then amount else 0 end) as total_expense
from public.transactions
group by month
order by month desc;

create or replace view view_category_summary as
select
  t.category_id,
  c.name,
  sum(case when t.type = 'expense' then t.amount else 0 end) as expense_amount
from public.transactions t
left join public.categories c on c.id = t.category_id
group by t.category_id, c.name
order by expense_amount desc;
```

## 4. Checklist

- [ ] Supabase project created and accessible.
- [ ] Project URL and anon key stored in `.env`.
- [ ] SQL schema executed without errors.
- [ ] Tables, policies, and views visible in the **Table Editor**.
- [ ] Ready to connect from the Astra Finance iOS app.

