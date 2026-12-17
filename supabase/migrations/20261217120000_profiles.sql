-- Profiles for Mlord accounts. One row per auth user.
-- No public read: a user can only read and edit their own row (RLS below).

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text not null,
  display_name text not null default '',
  avatar_url text,
  bio text not null default '',
  favorite_genres text[] not null default '{}',
  country text,
  gender text,
  age_confirmed boolean not null default false,
  terms_accepted_at timestamptz,
  username_changed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_username_format check (
    char_length(username) between 3 and 20
    and username ~ '^[a-z0-9_][a-z0-9_.]{1,18}[a-z0-9_]$'
    and position('..' in username) = 0
  ),
  constraint profiles_display_name_length check (
    char_length(display_name) between 1 and 40
  ),
  constraint profiles_bio_length check (char_length(bio) <= 160),
  constraint profiles_gender_values check (
    gender is null or gender in ('male', 'female', 'other')
  ),
  constraint profiles_country_length check (
    country is null or char_length(country) <= 56
  ),
  constraint profiles_avatar_length check (
    avatar_url is null or char_length(avatar_url) <= 300
  ),
  constraint profiles_genres_count check (array_length(favorite_genres, 1) is null or array_length(favorite_genres, 1) <= 12)
);

create unique index if not exists profiles_username_lower_key
  on public.profiles (lower(username));

-- Updated-at maintenance.
create or replace function public.set_profiles_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_profiles_updated_at();

-- Reserved and format helpers. Only the definer functions below call them.
create or replace function public.username_reserved(p_name text)
returns boolean
language sql
immutable
set search_path = public
as $$
  select lower(coalesce(p_name, '')) = any (array[
    'admin', 'administrator', 'support', 'mlord', 'root', 'moderator', 'mod',
    'system', 'help', 'official', 'staff', 'security', 'api', 'www', 'mail',
    'owner', 'superuser', 'team', 'contact', 'info', 'null', 'undefined', 'test'
  ]);
$$;

create or replace function public.username_valid(p_username text)
returns boolean
language sql
immutable
set search_path = public
as $$
  select p_username is not null
    and char_length(p_username) between 3 and 20
    and p_username ~ '^[a-z0-9_][a-z0-9_.]{1,18}[a-z0-9_]$'
    and position('..' in p_username) = 0
    and not public.username_reserved(p_username);
$$;

-- Public availability check: returns only true/false, never row data.
create or replace function public.is_username_available(p_username text)
returns boolean
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_username text := lower(trim(coalesce(p_username, '')));
begin
  if not public.username_valid(v_username) then
    return false;
  end if;
  return not exists (
    select 1 from public.profiles where lower(username) = v_username
  );
end;
$$;

-- Creates the profile of the signed-in user (Google sign-in or retry paths).
create or replace function public.create_profile(
  p_username text,
  p_display_name text,
  p_age_confirmed boolean,
  p_terms_accepted boolean
)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_username text := lower(trim(coalesce(p_username, '')));
  v_display text := trim(coalesce(p_display_name, ''));
  v_profile public.profiles;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;

  select * into v_profile from public.profiles where id = v_uid;
  if found then
    return v_profile;
  end if;

  if p_age_confirmed is distinct from true or p_terms_accepted is distinct from true then
    raise exception 'terms_required' using errcode = 'P0001';
  end if;
  if v_display = '' then
    raise exception 'display_name_required' using errcode = 'P0001';
  end if;
  if char_length(v_display) > 40 then
    raise exception 'display_name_too_long' using errcode = 'P0001';
  end if;
  if not public.username_valid(v_username) then
    raise exception 'username_invalid' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.profiles where lower(username) = v_username) then
    raise exception 'username_taken' using errcode = '23505';
  end if;

  insert into public.profiles (id, username, display_name, age_confirmed, terms_accepted_at)
  values (v_uid, v_username, v_display, true, now())
  on conflict (id) do nothing;

  select * into v_profile from public.profiles where id = v_uid;
  return v_profile;
end;
$$;

-- Changes the username at most once every 30 days.
create or replace function public.change_username(p_new_username text)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_username text := lower(trim(coalesce(p_new_username, '')));
  v_profile public.profiles;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;

  select * into v_profile from public.profiles where id = v_uid;
  if not found then
    raise exception 'profile_missing' using errcode = 'P0001';
  end if;
  if v_username = v_profile.username then
    return v_profile;
  end if;
  if not public.username_valid(v_username) then
    raise exception 'username_invalid' using errcode = 'P0001';
  end if;
  if v_profile.username_changed_at is not null
     and v_profile.username_changed_at + interval '30 days' > now() then
    raise exception 'username_cooldown' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.profiles
    where lower(username) = v_username and id <> v_uid
  ) then
    raise exception 'username_taken' using errcode = '23505';
  end if;

  update public.profiles
  set username = v_username,
      username_changed_at = now()
  where id = v_uid
  returning * into v_profile;

  return v_profile;
end;
$$;

-- Email sign-up passes username and display_name in user metadata. The row is
-- created here because there is no session before the email is confirmed.
-- Google sign-in has no username yet, so it waits for the profile dialog.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_username text := lower(trim(coalesce(new.raw_user_meta_data ->> 'username', '')));
  v_display text := trim(coalesce(new.raw_user_meta_data ->> 'display_name', ''));
  v_age boolean := lower(coalesce(new.raw_user_meta_data ->> 'age_confirmed', 'false')) = 'true';
  v_terms boolean := lower(coalesce(new.raw_user_meta_data ->> 'terms_accepted', 'false')) = 'true';
begin
  if v_username = '' or not public.username_valid(v_username) then
    return new;
  end if;
  if v_display = '' or char_length(v_display) > 40 then
    return new;
  end if;

  begin
    insert into public.profiles
      (id, username, display_name, age_confirmed, terms_accepted_at)
    values
      (new.id, v_username, v_display, v_age, case when v_terms then now() else null end)
    on conflict do nothing;
  exception
    when unique_violation then
      return new;
  end;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- Row level security: owner only, no public read and no direct insert/delete.
alter table public.profiles enable row level security;
alter table public.profiles force row level security;

drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
on public.profiles for select
to authenticated
using (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
on public.profiles for update
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

revoke all on public.profiles from public, anon, authenticated;
grant select on public.profiles to authenticated;
-- Users may edit only safe columns. username changes go through change_username.
grant update (display_name, avatar_url, bio, favorite_genres, country, gender)
  on public.profiles to authenticated;

revoke all on function public.username_reserved(text) from public;
revoke all on function public.username_valid(text) from public;
revoke all on function public.is_username_available(text) from public;
grant execute on function public.is_username_available(text) to anon, authenticated;
revoke all on function public.create_profile(text, text, boolean, boolean) from public;
grant execute on function public.create_profile(text, text, boolean, boolean) to authenticated;
revoke all on function public.change_username(text) from public;
grant execute on function public.change_username(text) to authenticated;
