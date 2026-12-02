-- 핏로그 DB 스키마
-- 사람(profiles)은 가족(household)으로 묶인다. 같은 가족끼리는 서로의 기록을 읽고,
-- 쓰기·수정·삭제는 자기 것만 할 수 있다. household 값이 곧 초대 코드다.

create extension if not exists pgcrypto;

create table public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  name        text not null check (char_length(name) between 1 and 20),
  household   uuid not null,
  sex         text check (sex in ('m','f')),
  height      numeric check (height between 100 and 250),
  weight      numeric check (weight between 25 and 300),
  favs        text[] not null default '{}',
  created_at  timestamptz not null default now()
);
create index profiles_household_idx on public.profiles(household);

-- 현재 로그인한 사람의 가족 코드 (RLS 안에서 재귀 없이 쓰려고 security definer)
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create or replace function private.my_household()
returns uuid
language sql stable security definer
set search_path = public
as $$ select household from public.profiles where id = auth.uid() $$;
revoke all on function private.my_household() from public, anon;
grant execute on function private.my_household() to authenticated;

create table public.logs (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  household   uuid not null default private.my_household(),
  started_at  timestamptz not null,
  ended_at    timestamptz,
  items       jsonb not null default '[]'::jsonb check (jsonb_typeof(items) = 'array'),
  created_at  timestamptz not null default now()
);
create index logs_household_started_idx on public.logs(household, started_at desc);
create index logs_user_idx on public.logs(user_id);

create table public.routines (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  household   uuid not null default private.my_household(),
  title       text not null check (char_length(title) between 1 and 40),
  items       jsonb not null default '[]'::jsonb check (jsonb_typeof(items) = 'array'),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index routines_household_idx on public.routines(household);
create index routines_user_idx on public.routines(user_id);

alter table public.profiles enable row level security;
alter table public.logs     enable row level security;
alter table public.routines enable row level security;

-- profiles: 같은 가족은 읽기, 본인만 생성·수정·삭제
create policy "profiles_select_family" on public.profiles for select to authenticated
  using (id = (select auth.uid()) or household = (select private.my_household()));
create policy "profiles_insert_self" on public.profiles for insert to authenticated
  with check (id = (select auth.uid()));
create policy "profiles_update_self" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy "profiles_delete_self" on public.profiles for delete to authenticated
  using (id = (select auth.uid()));

-- logs / routines: 같은 가족은 읽기, 본인 것만 쓰기
create policy "logs_select_family" on public.logs for select to authenticated
  using (household = (select private.my_household()));
create policy "logs_insert_self" on public.logs for insert to authenticated
  with check (user_id = (select auth.uid()) and household = (select private.my_household()));
create policy "logs_update_self" on public.logs for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()) and household = (select private.my_household()));
create policy "logs_delete_self" on public.logs for delete to authenticated
  using (user_id = (select auth.uid()));

create policy "routines_select_family" on public.routines for select to authenticated
  using (household = (select private.my_household()));
create policy "routines_insert_self" on public.routines for insert to authenticated
  with check (user_id = (select auth.uid()) and household = (select private.my_household()));
create policy "routines_update_self" on public.routines for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()) and household = (select private.my_household()));
create policy "routines_delete_self" on public.routines for delete to authenticated
  using (user_id = (select auth.uid()));

-- 기본 권한: 로그인한 사용자만, 익명은 접근 불가
revoke all on public.profiles, public.logs, public.routines from anon;
grant select, insert, update, delete on public.profiles, public.logs, public.routines to authenticated;

-- 가족 기록이 실시간으로 맞춰지도록
alter publication supabase_realtime add table public.logs, public.routines, public.profiles;

-- 대시보드·SQL에서 시간을 서울 기준으로 보이게 (저장값은 timestamptz라 앱 동작과 무관)
alter database postgres set timezone to 'Asia/Seoul';
