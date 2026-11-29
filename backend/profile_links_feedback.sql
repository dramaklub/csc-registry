-- Public profile links are optional. Older clients may omit the field on save.
alter table public.users add column social_url text check (social_url is null or social_url ~ '^https://[^[:space:]]+$');
grant update(social_url) on public.users to authenticated;

create function private.notify_session_feedback() returns trigger language plpgsql security definer set search_path='' as $$
begin
  insert into public.appointment_updates(user_id,changed_at)
  select recipients.id,clock_timestamp() from (
    select mentee_id as id from public.appointments where id=new.appointment_id
    union select mentor_id from public.participating_mentors where appointment_id=new.appointment_id
  ) recipients order by recipients.id
  on conflict(user_id) do update set changed_at=excluded.changed_at;
  return new;
end $$;
revoke all on function private.notify_session_feedback() from public,anon,authenticated;
create trigger notify_session_feedback after insert on public.mentee_feedback for each row execute function private.notify_session_feedback();
create or replace function public.save_clinic_profile(chosen_role text, details jsonb)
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
    social_url=case when details ? 'social_url' then nullif(trim(details->>'social_url'),'') else social_url end, specialties=coalesce(topics,specialties) where id=auth.uid();
end $$;
revoke all on function public.save_clinic_profile(text,jsonb) from public,anon;
grant execute on function public.save_clinic_profile(text,jsonb) to authenticated;

