-- F-15 同步骨架：每位使用者只看得到自己的資料（RLS），家人共享留待邀請功能。
-- 套用方式：supabase db push（或貼到 SQL Editor）。

create table if not exists public.profiles (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null,
  birth_year int,
  sex text not null default 'unspecified',
  height_cm int,
  target_weight_kg double precision,
  target_sbp int not null default 130,
  target_dbp int not null default 80,
  elder_mode boolean not null default false,
  quiet_start text,
  quiet_end text,
  bp_standard text not null default 'taiwanHome',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.bp_readings (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  profile_id text not null references public.profiles (id) on delete cascade,
  measured_at timestamptz not null,
  systolic int not null,
  diastolic int not null,
  pulse int,
  arm text,
  posture text,
  medication_taken boolean,
  note text,
  source text not null default 'manual',
  is_outlier boolean not null default false,
  is_backfilled boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.weight_readings (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  profile_id text not null references public.profiles (id) on delete cascade,
  measured_at timestamptz not null,
  weight_kg double precision not null,
  body_fat_pct double precision,
  is_fasting boolean,
  note text,
  source text not null default 'manual',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.reminders (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  profile_id text not null references public.profiles (id) on delete cascade,
  type text not null,
  time_of_day text not null,
  days_of_week text,
  enabled boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index if not exists idx_profiles_owner on public.profiles (owner_id);
create index if not exists idx_bp_owner_updated on public.bp_readings (owner_id, updated_at);
create index if not exists idx_weight_owner_updated on public.weight_readings (owner_id, updated_at);
create index if not exists idx_reminders_owner_updated on public.reminders (owner_id, updated_at);

alter table public.profiles enable row level security;
alter table public.bp_readings enable row level security;
alter table public.weight_readings enable row level security;
alter table public.reminders enable row level security;

do $$
declare
  table_name text;
begin
  foreach table_name in array array['profiles', 'bp_readings', 'weight_readings', 'reminders']
  loop
    execute format(
      'drop policy if exists %I_owner_all on public.%I',
      table_name, table_name
    );
    execute format(
      'create policy %I_owner_all on public.%I for all to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid())',
      table_name, table_name
    );
  end loop;
end $$;
