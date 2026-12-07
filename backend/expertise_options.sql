begin;
-- Register the additional topics accepted by save_clinic_profile.
-- Keep existing topic names so saved requests and mentor matches stay valid.
insert into public.topics (name) values
  ('Web development'), ('App Dev'), ('Java Programming'), ('C# Programming'),
  ('C++ Programming'), ('Python Programming'), ('Machine Learning'),
  ('Intro to networking'), ('Troubleshooting'), ('Multimedia Arts'),
  ('Blender'), ('Hardware'), ('UI/UX'), ('Data Analyst'), ('Quality Assurance')
on conflict (name) do nothing;

-- An existing mentor can keep or remove a retired specialty. New additions still require a catalog entry.
create or replace function public.save_clinic_profile(chosen_role text, details jsonb)
returns void language plpgsql security invoker set search_path='' as $$
declare saved_role text; saved_topics text[]; topics text[];
begin
  select role,specialties into saved_role,saved_topics from public.users where id=auth.uid() for update;
  if not found then raise exception 'Profile unavailable'; end if;
  if saved_role is null then perform public.complete_onboarding(chosen_role);
  elsif saved_role is distinct from chosen_role then raise exception 'Your role has already been set'; end if;
  if nullif(trim(details->>'first_name'),'') is null then raise exception 'Enter your first name'; end if;
  if chosen_role='mentor' then
    select array(select distinct jsonb_array_elements_text(details->'specialties')) into topics;
    if exists(select 1 from unnest(topics) t where not (t = any(coalesce(saved_topics, '{}'::text[]))) and not exists(select 1 from public.topics where name=t and name<>'Other')) then raise exception 'Unknown specialty'; end if;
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


commit;
