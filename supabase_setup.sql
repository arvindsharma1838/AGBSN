create table if not exists public.agbsn_staff (
  user_id uuid primary key references auth.users (id) on delete cascade
);

create table if not exists public.registrations (
  id uuid primary key,
  submitted_at timestamptz not null default now(),
  category text not null check (
    category in ('normal', 'adhik_aayu', 'widow_widower')
  ),
  reviewed boolean not null default false,
  details jsonb not null,
  photo_path text
);

alter table public.agbsn_staff enable row level security;
alter table public.registrations enable row level security;

revoke all on table public.agbsn_staff from anon, authenticated;
revoke all on table public.registrations from anon, authenticated;
grant insert on table public.registrations to anon, authenticated;
grant select on table public.registrations to authenticated;
grant update (reviewed) on table public.registrations to authenticated;

create or replace function public.is_agbsn_staff()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.agbsn_staff
    where user_id = auth.uid()
  );
$$;

revoke all on function public.is_agbsn_staff() from public, anon;
grant execute on function public.is_agbsn_staff() to authenticated;

drop policy if exists "public can submit registrations" on public.registrations;
create policy "public can submit registrations"
on public.registrations
for insert
to anon, authenticated
with check (
  category in ('normal', 'adhik_aayu', 'widow_widower')
  and reviewed = false
  and jsonb_typeof(details) = 'object'
  and details ?& array[
    'name', 'gender', 'dob', 'age', 'height', 'race', 'manglik',
    'whatsapp', 'education', 'occupation', 'fatherOccupation',
    'fatherName', 'motherName', 'birthTime', 'birthPlace', 'address'
  ]
  and coalesce(details ->> 'name', '') <> ''
  and coalesce(details ->> 'whatsapp', '') <> ''
  and case
    when coalesce(details ->> 'age', '') ~ '^[0-9]{1,3}$'
    then (details ->> 'age')::integer between 18 and 100
    else false
  end
  and (
    photo_path is null
    or photo_path ~ (
      '^' || id::text || '/[0-9a-f-]{36}[.](jpg|png|webp)$'
    )
  )
);

drop policy if exists "staff can view registrations" on public.registrations;
create policy "staff can view registrations"
on public.registrations
for select
to authenticated
using (public.is_agbsn_staff());

drop policy if exists "staff can review registrations" on public.registrations;
create policy "staff can review registrations"
on public.registrations
for update
to authenticated
using (public.is_agbsn_staff())
with check (public.is_agbsn_staff());

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'agbsn-photos',
  'agbsn-photos',
  false,
  6291456,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = false,
    file_size_limit = 6291456,
    allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "public can upload profile photos" on storage.objects;
create policy "public can upload profile photos"
on storage.objects
for insert
to anon, authenticated
with check (
  bucket_id = 'agbsn-photos'
  and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](jpg|png|webp)$'
);

drop policy if exists "staff can view profile photos" on storage.objects;
create policy "staff can view profile photos"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'agbsn-photos'
  and public.is_agbsn_staff()
);
