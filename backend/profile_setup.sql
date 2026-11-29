create table public.mentor_weekly_hours (
  mentor_id uuid not null references public.users(id) on delete cascade,
  weekday integer not null check (weekday between 1 and 7),
  start_minute integer not null check (start_minute between 0 and 1438),
  end_minute integer not null check (end_minute between 1 and 1439 and end_minute > start_minute),
  primary key (mentor_id,weekday,start_minute)
);
alter table public.mentor_weekly_hours enable row level security;
revoke all on public.mentor_weekly_hours from public, anon, authenticated;
grant select,insert,delete on public.mentor_weekly_hours to authenticated;
create policy own_mentor_hours on public.mentor_weekly_hours for all to authenticated
using (mentor_id=(select auth.uid()))
with check (mentor_id=(select auth.uid()) and exists(select 1 from public.users u where u.id=mentor_id and u.role='mentor'));

create policy published_mentor_hours on public.mentor_weekly_hours for select to authenticated
using (exists(select 1 from public.users u where u.id=mentor_id and u.role='mentor'));

create function public.save_clinic_profile(chosen_role text, details jsonb)
returns void language plpgsql security invoker set search_path='' as $$
declare saved_role text; topics text[];
begin
  select role into saved_role from public.users where id=auth.uid() for update;
  if not found then raise exception 'Profile unavailable'; end if;
  if saved_role is null then perform public.complete_onboarding(chosen_role);
  elsif saved_role is distinct from chosen_role then raise exception 'Your role has already been set'; end if;
  if nullif(trim(details->>'first_name'),'') is null then raise exception 'Enter your first name'; end if;
  if chosen_role='mentor' then
    select array(select distinct jsonb_array_elements_text(details->'specialties')) into topics;
    if exists(select 1 from unnest(topics) t where not exists(select 1 from public.topics where name=t and name<>'Other')) then raise exception 'Unknown specialty'; end if;
    delete from public.mentor_weekly_hours where mentor_id=auth.uid();
    insert into public.mentor_weekly_hours select auth.uid(), weekday,start_minute,end_minute
      from jsonb_to_recordset(details->'hours') as h(weekday int,start_minute int,end_minute int);
    if exists(select 1 from public.mentor_weekly_hours a join public.mentor_weekly_hours b
      on a.mentor_id=b.mentor_id and a.weekday=b.weekday and a.start_minute<b.start_minute and b.start_minute<a.end_minute
      where a.mentor_id=auth.uid()) then raise exception 'Overlapping availability'; end if;
  end if;
  update public.users set first_name=trim(details->>'first_name'),last_name=coalesce(trim(details->>'last_name'),''),
    course=nullif(trim(details->>'course'),''),year_level=(details->>'year_level')::int,bio=nullif(trim(details->>'bio'),''),
    specialties=coalesce(topics,specialties) where id=auth.uid();
end $$;
revoke all on function public.save_clinic_profile(text,jsonb) from public,anon;
grant execute on function public.save_clinic_profile(text,jsonb) to authenticated;
