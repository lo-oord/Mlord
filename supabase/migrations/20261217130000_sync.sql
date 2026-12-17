-- Account data sync: library, progress, bookmarks, history, daily stats and
-- display settings. Every row belongs to one auth user and is deleted with
-- that account through ON DELETE CASCADE. RLS lets a user touch own rows only.

-- 1. Tables -----------------------------------------------------------------

create table if not exists public.library_entries (
  user_id uuid not null references auth.users (id) on delete cascade,
  source_id text not null check (char_length(source_id) between 1 and 64),
  manga_id text not null check (char_length(manga_id) between 1 and 200),
  category text not null check (category in ('reading', 'later', 'completed', 'soon')),
  snapshot jsonb not null default '{}'::jsonb,
  added_at timestamptz not null default now(),
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, source_id, manga_id),
  constraint library_entries_snapshot_size check (pg_column_size(snapshot) <= 20480)
);

create table if not exists public.reading_progress (
  user_id uuid not null references auth.users (id) on delete cascade,
  source_id text not null check (char_length(source_id) between 1 and 64),
  manga_id text not null check (char_length(manga_id) between 1 and 200),
  last_chapter_id text,
  last_chapter_number double precision,
  last_page integer not null default 0 check (last_page >= 0),
  scroll_fraction double precision not null default 0 check (scroll_fraction >= 0 and scroll_fraction <= 1),
  read_chapter_ids text[] not null default '{}',
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, source_id, manga_id),
  constraint reading_progress_chapters_len check (cardinality(read_chapter_ids) <= 5000)
);

create table if not exists public.bookmarks (
  user_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  source_id text not null check (char_length(source_id) between 1 and 64),
  manga_id text not null check (char_length(manga_id) between 1 and 200),
  chapter_id text not null check (char_length(chapter_id) between 1 and 100),
  page_index integer not null default 0 check (page_index >= 0),
  note text check (note is null or char_length(note) <= 1000),
  created_at timestamptz not null default now(),
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create table if not exists public.reading_history (
  user_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  source_id text not null check (char_length(source_id) between 1 and 64),
  manga_id text not null check (char_length(manga_id) between 1 and 200),
  chapter_id text not null check (char_length(chapter_id) between 1 and 100),
  chapter_number double precision,
  read_at timestamptz not null default now(),
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

create table if not exists public.reading_stats_daily (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  seconds_read integer not null default 0 check (seconds_read >= 0),
  chapters_read integer not null default 0 check (chapters_read >= 0),
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, day)
);

-- Only display preferences and reader display prefs. Device prefs (downloads,
-- cache, permissions, notifications, brightness, source choice) never sync.
create table if not exists public.user_settings (
  user_id uuid not null primary key references auth.users (id) on delete cascade,
  settings jsonb not null default '{}'::jsonb,
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  constraint user_settings_size check (pg_column_size(settings) <= 8192)
);

-- 2. Indexes -----------------------------------------------------------------

create index if not exists library_entries_user_updated_idx on public.library_entries (user_id, updated_at);
create index if not exists reading_progress_user_updated_idx on public.reading_progress (user_id, updated_at);
create index if not exists bookmarks_user_updated_idx on public.bookmarks (user_id, updated_at);
create index if not exists reading_history_user_updated_idx on public.reading_history (user_id, updated_at);
create index if not exists reading_history_user_read_idx on public.reading_history (user_id, read_at desc);
create index if not exists reading_stats_user_updated_idx on public.reading_stats_daily (user_id, updated_at);
create index if not exists user_settings_user_updated_idx on public.user_settings (user_id, updated_at);

-- 3. updated_at maintenance --------------------------------------------------

create or replace function public.sync_set_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

do $$
declare
  t text;
begin
  foreach t in array array[
    'library_entries', 'reading_progress', 'bookmarks',
    'reading_history', 'reading_stats_daily', 'user_settings'
  ] loop
    execute format('drop trigger if exists %I on public.%I', t || '_set_updated_at', t);
    execute format(
      'create trigger %I before insert or update on public.%I for each row execute function public.sync_set_updated_at()',
      t || '_set_updated_at', t
    );
  end loop;
end;
$$;

-- 4. RLS: owner-only read and write, no public read --------------------------

do $$
declare
  t text;
begin
  foreach t in array array[
    'library_entries', 'reading_progress', 'bookmarks',
    'reading_history', 'reading_stats_daily', 'user_settings'
  ] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on table public.%I from anon', t);
    execute format('revoke all on table public.%I from public', t);
    execute format('grant select, insert, update, delete on table public.%I to authenticated', t);

    execute format('drop policy if exists %I on public.%I', t || '_select_own', t);
    execute format('drop policy if exists %I on public.%I', t || '_insert_own', t);
    execute format('drop policy if exists %I on public.%I', t || '_update_own', t);
    execute format('drop policy if exists %I on public.%I', t || '_delete_own', t);

    execute format(
      'create policy %I on public.%I for select to authenticated using ((select auth.uid()) = user_id)',
      t || '_select_own', t
    );
    execute format(
      'create policy %I on public.%I for insert to authenticated with check ((select auth.uid()) = user_id)',
      t || '_insert_own', t
    );
    execute format(
      'create policy %I on public.%I for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id)',
      t || '_update_own', t
    );
    execute format(
      'create policy %I on public.%I for delete to authenticated using ((select auth.uid()) = user_id)',
      t || '_delete_own', t
    );
  end loop;
end;
$$;

-- 5. Server clock ------------------------------------------------------------

create or replace function public.server_now()
returns timestamptz
language sql
volatile
security definer
set search_path = public
as $$
  select now();
$$;

-- 6. Pull with a cursor ------------------------------------------------------

create or replace function public.pull_changes(
  p_table text,
  p_since timestamptz,
  p_limit integer default 200
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_rows jsonb := '[]'::jsonb;
  v_cursor timestamptz;
  v_since timestamptz := coalesce(p_since, 'epoch'::timestamptz);
  v_limit integer := greatest(1, least(coalesce(p_limit, 200), 500));
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;

  if p_table = 'library_entries' then
    select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb), max(r.updated_at)
      into v_rows, v_cursor
      from (select * from public.library_entries
             where user_id = v_uid and updated_at > v_since
             order by updated_at asc limit v_limit) r;
  elsif p_table = 'reading_progress' then
    select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb), max(r.updated_at)
      into v_rows, v_cursor
      from (select * from public.reading_progress
             where user_id = v_uid and updated_at > v_since
             order by updated_at asc limit v_limit) r;
  elsif p_table = 'bookmarks' then
    select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb), max(r.updated_at)
      into v_rows, v_cursor
      from (select * from public.bookmarks
             where user_id = v_uid and updated_at > v_since
             order by updated_at asc limit v_limit) r;
  elsif p_table = 'reading_history' then
    select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb), max(r.updated_at)
      into v_rows, v_cursor
      from (select * from public.reading_history
             where user_id = v_uid and updated_at > v_since
             order by updated_at asc limit v_limit) r;
  elsif p_table = 'reading_stats_daily' then
    select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb), max(r.updated_at)
      into v_rows, v_cursor
      from (select * from public.reading_stats_daily
             where user_id = v_uid and updated_at > v_since
             order by updated_at asc limit v_limit) r;
  elsif p_table = 'user_settings' then
    select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb), max(r.updated_at)
      into v_rows, v_cursor
      from (select * from public.user_settings
             where user_id = v_uid and updated_at > v_since
             order by updated_at asc limit v_limit) r;
  else
    raise exception 'invalid_table' using errcode = 'P0001';
  end if;

  return jsonb_build_object(
    'rows', v_rows,
    'cursor', coalesce(v_cursor, v_since)
  );
end;
$$;

-- 7. Batched upserts, newest wins on client_updated_at ----------------------

create or replace function public.upsert_library_entries(p_rows jsonb)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_count integer := 0;
  v_row jsonb;
  v_snapshot jsonb;
  v_ts timestamptz;
  v_deleted timestamptz;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  if p_rows is null or jsonb_typeof(p_rows) <> 'array' then
    raise exception 'invalid_payload' using errcode = 'P0001';
  end if;
  if jsonb_array_length(p_rows) > 100 then
    raise exception 'batch_too_large' using errcode = 'P0001';
  end if;

  for v_row in select value from jsonb_array_elements(p_rows) loop
    v_snapshot := coalesce(v_row->'snapshot', '{}'::jsonb);
    if jsonb_typeof(v_snapshot) <> 'object' or pg_column_size(v_snapshot) > 20480 then
      raise exception 'payload_too_large' using errcode = 'P0001';
    end if;
    v_ts := coalesce((v_row->>'client_updated_at')::timestamptz, now());
    v_deleted := nullif(v_row->>'deleted_at', '')::timestamptz;

    insert into public.library_entries (
      user_id, source_id, manga_id, category, snapshot, added_at,
      client_updated_at, updated_at, deleted_at
    ) values (
      v_uid,
      coalesce(v_row->>'source_id', ''),
      coalesce(v_row->>'manga_id', ''),
      coalesce(v_row->>'category', 'later'),
      v_snapshot,
      coalesce((v_row->>'added_at')::timestamptz, now()),
      v_ts,
      now(),
      v_deleted
    )
    on conflict (user_id, source_id, manga_id) do update set
      category = excluded.category,
      snapshot = excluded.snapshot,
      added_at = excluded.added_at,
      deleted_at = excluded.deleted_at,
      client_updated_at = excluded.client_updated_at,
      updated_at = now()
    where excluded.client_updated_at >= public.library_entries.client_updated_at;

    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

create or replace function public.upsert_reading_progress(p_rows jsonb)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_count integer := 0;
  v_row jsonb;
  v_ts timestamptz;
  v_read text[];
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  if p_rows is null or jsonb_typeof(p_rows) <> 'array' then
    raise exception 'invalid_payload' using errcode = 'P0001';
  end if;
  if jsonb_array_length(p_rows) > 100 then
    raise exception 'batch_too_large' using errcode = 'P0001';
  end if;

  for v_row in select value from jsonb_array_elements(p_rows) loop
    v_ts := coalesce((v_row->>'client_updated_at')::timestamptz, now());
    v_read := coalesce(array(
      select jsonb_array_elements_text(
        case when jsonb_typeof(v_row->'read_chapter_ids') = 'array'
             then v_row->'read_chapter_ids' else '[]'::jsonb end
      )
    ), '{}'::text[]);

    insert into public.reading_progress (
      user_id, source_id, manga_id, last_chapter_id, last_chapter_number,
      last_page, scroll_fraction, read_chapter_ids, client_updated_at,
      updated_at
    ) values (
      v_uid,
      coalesce(v_row->>'source_id', ''),
      coalesce(v_row->>'manga_id', ''),
      nullif(v_row->>'last_chapter_id', ''),
      nullif(v_row->>'last_chapter_number', '')::double precision,
      coalesce((v_row->>'last_page')::integer, 0),
      least(greatest(coalesce((v_row->>'scroll_fraction')::double precision, 0), 0), 1),
      v_read,
      v_ts,
      now()
    )
    on conflict (user_id, source_id, manga_id) do update set
      last_chapter_id = case
        when excluded.client_updated_at >= public.reading_progress.client_updated_at
        then excluded.last_chapter_id else public.reading_progress.last_chapter_id end,
      last_chapter_number = case
        when excluded.client_updated_at >= public.reading_progress.client_updated_at
        then excluded.last_chapter_number else public.reading_progress.last_chapter_number end,
      last_page = case
        when excluded.client_updated_at >= public.reading_progress.client_updated_at
        then excluded.last_page else public.reading_progress.last_page end,
      scroll_fraction = case
        when excluded.client_updated_at >= public.reading_progress.client_updated_at
        then excluded.scroll_fraction else public.reading_progress.scroll_fraction end,
      read_chapter_ids = (
        select coalesce(array_agg(distinct x order by x), '{}'::text[])
        from unnest(public.reading_progress.read_chapter_ids || excluded.read_chapter_ids) as x
      ),
      client_updated_at = greatest(public.reading_progress.client_updated_at, excluded.client_updated_at),
      updated_at = now();

    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

create or replace function public.upsert_bookmarks(p_rows jsonb)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_count integer := 0;
  v_row jsonb;
  v_ts timestamptz;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  if p_rows is null or jsonb_typeof(p_rows) <> 'array' then
    raise exception 'invalid_payload' using errcode = 'P0001';
  end if;
  if jsonb_array_length(p_rows) > 100 then
    raise exception 'batch_too_large' using errcode = 'P0001';
  end if;

  for v_row in select value from jsonb_array_elements(p_rows) loop
    v_ts := coalesce((v_row->>'client_updated_at')::timestamptz, now());
    if char_length(coalesce(v_row->>'note', '')) > 1000 then
      raise exception 'payload_too_large' using errcode = 'P0001';
    end if;

    insert into public.bookmarks (
      user_id, id, source_id, manga_id, chapter_id, page_index, note,
      created_at, client_updated_at, updated_at, deleted_at
    ) values (
      v_uid,
      (v_row->>'id')::uuid,
      coalesce(v_row->>'source_id', ''),
      coalesce(v_row->>'manga_id', ''),
      coalesce(v_row->>'chapter_id', ''),
      coalesce((v_row->>'page_index')::integer, 0),
      nullif(v_row->>'note', ''),
      coalesce((v_row->>'created_at')::timestamptz, now()),
      v_ts,
      now(),
      nullif(v_row->>'deleted_at', '')::timestamptz
    )
    on conflict (user_id, id) do update set
      source_id = excluded.source_id,
      manga_id = excluded.manga_id,
      chapter_id = excluded.chapter_id,
      page_index = excluded.page_index,
      note = excluded.note,
      created_at = excluded.created_at,
      deleted_at = excluded.deleted_at,
      client_updated_at = excluded.client_updated_at,
      updated_at = now()
    where excluded.client_updated_at >= public.bookmarks.client_updated_at;

    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

create or replace function public.upsert_reading_history(p_rows jsonb)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_count integer := 0;
  v_row jsonb;
  v_ts timestamptz;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  if p_rows is null or jsonb_typeof(p_rows) <> 'array' then
    raise exception 'invalid_payload' using errcode = 'P0001';
  end if;
  if jsonb_array_length(p_rows) > 100 then
    raise exception 'batch_too_large' using errcode = 'P0001';
  end if;

  for v_row in select value from jsonb_array_elements(p_rows) loop
    v_ts := coalesce((v_row->>'client_updated_at')::timestamptz, now());
    insert into public.reading_history (
      user_id, id, source_id, manga_id, chapter_id, chapter_number, read_at,
      client_updated_at, updated_at
    ) values (
      v_uid,
      coalesce(nullif(v_row->>'id', '')::uuid, gen_random_uuid()),
      coalesce(v_row->>'source_id', ''),
      coalesce(v_row->>'manga_id', ''),
      coalesce(v_row->>'chapter_id', ''),
      nullif(v_row->>'chapter_number', '')::double precision,
      coalesce((v_row->>'read_at')::timestamptz, now()),
      v_ts,
      now()
    )
    on conflict (user_id, id) do update set
      source_id = excluded.source_id,
      manga_id = excluded.manga_id,
      chapter_id = excluded.chapter_id,
      chapter_number = excluded.chapter_number,
      read_at = excluded.read_at,
      client_updated_at = excluded.client_updated_at,
      updated_at = now()
    where excluded.client_updated_at >= public.reading_history.client_updated_at;

    v_count := v_count + 1;
  end loop;

  -- Keep only the newest 200 history rows of this user.
  delete from public.reading_history
  where user_id = v_uid
    and id in (
      select id from (
        select id, row_number() over (order by read_at desc, id desc) as rn
        from public.reading_history where user_id = v_uid
      ) ranked where ranked.rn > 200
    );

  return v_count;
end;
$$;

create or replace function public.upsert_reading_stats_daily(p_rows jsonb)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_count integer := 0;
  v_row jsonb;
  v_ts timestamptz;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  if p_rows is null or jsonb_typeof(p_rows) <> 'array' then
    raise exception 'invalid_payload' using errcode = 'P0001';
  end if;
  if jsonb_array_length(p_rows) > 100 then
    raise exception 'batch_too_large' using errcode = 'P0001';
  end if;

  for v_row in select value from jsonb_array_elements(p_rows) loop
    v_ts := coalesce((v_row->>'client_updated_at')::timestamptz, now());
    insert into public.reading_stats_daily (
      user_id, day, seconds_read, chapters_read, client_updated_at, updated_at
    ) values (
      v_uid,
      (v_row->>'day')::date,
      greatest(coalesce((v_row->>'seconds_read')::integer, 0), 0),
      greatest(coalesce((v_row->>'chapters_read')::integer, 0), 0),
      v_ts,
      now()
    )
    on conflict (user_id, day) do update set
      seconds_read = greatest(public.reading_stats_daily.seconds_read, excluded.seconds_read),
      chapters_read = greatest(public.reading_stats_daily.chapters_read, excluded.chapters_read),
      client_updated_at = greatest(public.reading_stats_daily.client_updated_at, excluded.client_updated_at),
      updated_at = now();

    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

create or replace function public.upsert_user_settings(p_rows jsonb)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_count integer := 0;
  v_row jsonb;
  v_settings jsonb;
  v_ts timestamptz;
  v_bad text[];
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  if p_rows is null or jsonb_typeof(p_rows) <> 'array' then
    raise exception 'invalid_payload' using errcode = 'P0001';
  end if;
  if jsonb_array_length(p_rows) > 1 then
    raise exception 'batch_too_large' using errcode = 'P0001';
  end if;

  for v_row in select value from jsonb_array_elements(p_rows) loop
    v_settings := coalesce(v_row->'settings', '{}'::jsonb);
    if jsonb_typeof(v_settings) <> 'object' or pg_column_size(v_settings) > 8192 then
      raise exception 'payload_too_large' using errcode = 'P0001';
    end if;

    select array_agg(k) into v_bad
    from jsonb_object_keys(v_settings) as k
    where k not in (
      'theme', 'amoled', 'fontSize', 'languageCode', 'readerMode',
      'readerDirection', 'readerFit', 'readerBackground', 'readerShowDivider',
      'readerAutoHide', 'readerHideDelay', 'readerVolumeKeys'
    );
    if v_bad is not null then
      raise exception 'invalid_setting_key' using errcode = 'P0001';
    end if;

    v_ts := coalesce((v_row->>'client_updated_at')::timestamptz, now());
    insert into public.user_settings (
      user_id, settings, client_updated_at, updated_at
    ) values (v_uid, v_settings, v_ts, now())
    on conflict (user_id) do update set
      settings = excluded.settings,
      client_updated_at = excluded.client_updated_at,
      updated_at = now()
    where excluded.client_updated_at >= public.user_settings.client_updated_at;

    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

-- 8. Maintenance helpers -----------------------------------------------------

create or replace function public.sync_clear_all()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  delete from public.library_entries where user_id = v_uid;
  delete from public.reading_progress where user_id = v_uid;
  delete from public.bookmarks where user_id = v_uid;
  delete from public.reading_history where user_id = v_uid;
  delete from public.reading_stats_daily where user_id = v_uid;
  delete from public.user_settings where user_id = v_uid;
end;
$$;

create or replace function public.sync_cleanup_tombstones()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_cutoff timestamptz := now() - interval '60 days';
  v_count integer := 0;
  v_removed integer := 0;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;

  delete from public.library_entries
  where user_id = v_uid and deleted_at is not null and deleted_at < v_cutoff;
  get diagnostics v_removed = row_count;
  v_count := v_count + v_removed;

  delete from public.bookmarks
  where user_id = v_uid and deleted_at is not null and deleted_at < v_cutoff;
  get diagnostics v_removed = row_count;
  v_count := v_count + v_removed;

  return v_count;
end;
$$;

-- 9. Function privileges -----------------------------------------------------

do $$
declare
  f text;
begin
  foreach f in array array[
    'server_now', 'pull_changes', 'upsert_library_entries',
    'upsert_reading_progress', 'upsert_bookmarks', 'upsert_reading_history',
    'upsert_reading_stats_daily', 'upsert_user_settings', 'sync_clear_all',
    'sync_cleanup_tombstones'
  ] loop
    execute format('revoke all on function public.%I from public', f);
    execute format('revoke all on function public.%I from anon', f);
  end loop;
end;
$$;

grant execute on function public.server_now() to authenticated;
grant execute on function public.pull_changes(text, timestamptz, integer) to authenticated;
grant execute on function public.upsert_library_entries(jsonb) to authenticated;
grant execute on function public.upsert_reading_progress(jsonb) to authenticated;
grant execute on function public.upsert_bookmarks(jsonb) to authenticated;
grant execute on function public.upsert_reading_history(jsonb) to authenticated;
grant execute on function public.upsert_reading_stats_daily(jsonb) to authenticated;
grant execute on function public.upsert_user_settings(jsonb) to authenticated;
grant execute on function public.sync_clear_all() to authenticated;
grant execute on function public.sync_cleanup_tombstones() to authenticated;
