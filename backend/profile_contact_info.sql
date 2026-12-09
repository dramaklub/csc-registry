-- Optional public contact info, multiple social/portfolio links, and Google avatar persistence on profile save.
-- Safe to run on existing deployments (additive & backwards-compatible).

alter table public.users add column if not exists photo_url text;
alter table public.users add column if not exists contact_email text;
alter table public.users add column if not exists contact_number text;
alter table public.users add column if not exists social_links text[] not null default '{}';

-- Backfill social_links from existing social_url rows where needed.
update public.users
set social_links = array[social_url]
where social_url is not null
  and trim(social_url) <> ''
  and coalesce(array_length(social_links, 1), 0) = 0;

grant update(photo_url, contact_email, contact_number, social_links)
  on public.users to authenticated;

create or replace function public.save_clinic_profile(chosen_role text, details jsonb)
returns void language plpgsql security invoker set search_path='' as $$
declare
  saved_role text;
  topics text[];
  parsed_links text[];
  primary_link text;
begin
  select role into saved_role from public.users where id=auth.uid() for update;
  if not found then raise exception 'Profile unavailable'; end if;
  if saved_role is null then
    perform public.complete_onboarding(chosen_role);
  elsif saved_role is distinct from chosen_role then
    raise exception 'Your role has already been set';
  end if;

  if nullif(trim(details->>'first_name'),'') is null then
    raise exception 'Enter your first name';
  end if;

  if chosen_role='mentor' then
    select array(select distinct jsonb_array_elements_text(details->'specialties')) into topics;
    if exists(
      select 1 from unnest(topics) t
      where not exists(select 1 from public.topics where name=t and name<>'Other')
    ) then
      raise exception 'Unknown specialty';
    end if;
    delete from public.mentor_weekly_hours where mentor_id=auth.uid();
    insert into public.mentor_weekly_hours
      select auth.uid(), weekday, start_minute, end_minute
      from jsonb_to_recordset(details->'hours') as h(weekday int, start_minute int, end_minute int);
    if exists(
      select 1 from public.mentor_weekly_hours a join public.mentor_weekly_hours b
      on a.mentor_id=b.mentor_id and a.weekday=b.weekday
         and a.start_minute<b.start_minute and b.start_minute<a.end_minute
      where a.mentor_id=auth.uid()
    ) then
      raise exception 'Overlapping availability';
    end if;
  end if;

  if details ? 'social_links' and jsonb_typeof(details->'social_links') = 'array' then
    select coalesce(array_agg(cleaned), '{}')
      into parsed_links
      from (
        select distinct trim(val) as cleaned
        from jsonb_array_elements_text(details->'social_links') as val
        where trim(val) ~ '^https://[^[:space:]]+$'
      ) valid_links;
    primary_link := parsed_links[1];
  elsif details ? 'social_url' then
    primary_link := nullif(trim(details->>'social_url'), '');
    if primary_link is not null and primary_link ~ '^https://[^[:space:]]+$' then
      parsed_links := array[primary_link];
    else
      parsed_links := '{}';
    end if;
  end if;

  update public.users set
    first_name = trim(details->>'first_name'),
    last_name = coalesce(trim(details->>'last_name'), ''),
    course = nullif(trim(details->>'course'), ''),
    year_level = (details->>'year_level')::int,
    bio = nullif(trim(details->>'bio'), ''),
    photo_url = case
      when details ? 'photo_url' and nullif(trim(details->>'photo_url'), '') is not null
        then trim(details->>'photo_url')
      else photo_url
    end,
    social_links = case
      when parsed_links is not null then parsed_links
      else social_links
    end,
    social_url = case
      when parsed_links is not null then primary_link
      when details ? 'social_url' then nullif(trim(details->>'social_url'), '')
      else social_url
    end,
    contact_email = case
      when details ? 'contact_email' then nullif(trim(details->>'contact_email'), '')
      else contact_email
    end,
    contact_number = case
      when details ? 'contact_number' then nullif(trim(details->>'contact_number'), '')
      else contact_number
    end,
    specialties = coalesce(topics, specialties)
  where id = auth.uid();
end $$;

revoke all on function public.save_clinic_profile(text, jsonb) from public, anon;
grant execute on function public.save_clinic_profile(text, jsonb) to authenticated;
