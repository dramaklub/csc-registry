begin;
alter table public.appointments add column if not exists started_at timestamptz,
 add column if not exists notes_started boolean not null default false;
create or replace function private.stamp_session_start() returns trigger
language plpgsql set search_path='' as $$
begin
 if new.status='in_progress' and old.status is distinct from new.status then
   new.started_at:=clock_timestamp();
 end if;
 return new;
end $$;
drop trigger if exists stamp_session_start on public.appointments;
create trigger stamp_session_start before update of status on public.appointments
for each row execute function private.stamp_session_start();
create or replace function public.set_session_notes_started(room_id uuid, editing boolean)
returns void language plpgsql security definer set search_path='' as $$
begin
 update public.appointments a set notes_started=editing where a.id=room_id
 and a.status='in_progress' and exists(select 1 from public.participating_mentors pm
 where pm.appointment_id=a.id and pm.is_primary and pm.mentor_id=(select auth.uid()));
 if not found then raise exception 'Active primary mentor required'; end if;
end $$;
revoke all on function public.set_session_notes_started(uuid,boolean) from public,anon;
grant execute on function public.set_session_notes_started(uuid,boolean) to authenticated;
drop policy if exists own_request_flag on public.appointment_flags;
create policy own_request_flag on public.appointment_flags for select to authenticated
using(exists(select 1 from public.appointments a where a.id=appointment_id and a.mentee_id=(select auth.uid())));
create or replace function public.appointment_detail(room_id uuid) returns jsonb
language sql stable security invoker set search_path='' as $$
  select jsonb_build_object(
    'started_at',a.started_at,'notes_started',a.notes_started,'id',a.id,'topic',a.topic,'custom_topic',a.custom_topic,'status',a.status,
    'mentee_id',a.mentee_id,'mentee_name',trim(concat_ws(' ',student.first_name,student.last_name)),
    'target_mentor_id',a.target_mentor_id,'scheduled_at',a.scheduled_at,
    'course_code',a.course_code,'professor_name',a.professor_name,
    'mentee_ready',a.mentee_ready,'mentor_ready',a.mentor_ready,'is_star',f.is_star,
    'mentors',coalesce((
      select jsonb_agg(jsonb_build_object('id',p.mentor_id,'name',trim(concat_ws(' ',u.first_name,u.last_name)),
        'is_primary',p.is_primary) order by p.is_primary desc,u.last_name,u.first_name,p.mentor_id)
      from public.participating_mentors p join public.users u on u.id=p.mentor_id
      where p.appointment_id=a.id
    ),'[]'::jsonb),
    'can_claim',viewer.role='mentor' and a.status='pending',
    'can_join',viewer.role='mentor' and mine.id is null and a.status in ('accepted','in_progress'),
    'can_ready',a.status='accepted' and ((viewer.id=a.mentee_id and not a.mentee_ready)
       or (coalesce(mine.is_primary,false) and not a.mentor_ready)),
    'can_finalize',a.status='in_progress' and coalesce(mine.is_primary,false)
  )
  from public.appointments a join public.users student on student.id=a.mentee_id
  join public.users viewer on viewer.id=(select auth.uid())
  left join public.participating_mentors mine on mine.appointment_id=a.id and mine.mentor_id=viewer.id
  left join public.appointment_flags f on f.appointment_id=a.id
  where a.id=room_id;
$$;

-- Each call reads a fresh, consistently ordered snapshot under the caller's RLS.
create or replace function public.appointment_feed() returns jsonb
language sql stable security invoker set search_path = '' as $$
  select coalesce(jsonb_agg(to_jsonb(item) order by item.created_at desc, item.id), '[]'::jsonb)
  from (
    select a.id, a.started_at, a.status, a.created_at, a.scheduled_at,
      coalesce(a.custom_topic, a.topic) as topic,
      trim(concat_ws(' ', student.first_name, student.last_name)) as mentee_name,
      case when lead.id is not null then trim(concat_ws(' ', lead.first_name, lead.last_name)) end as mentor_name,
      exists(select 1 from public.mentee_feedback feedback where feedback.appointment_id=a.id) as feedback_submitted,
      a.mentee_ready, a.mentor_ready, logs.notes, flags.is_star,
      case when a.status in ('completed','cancelled') then 'history'
           when a.status <> 'pending' then 'active'
           when viewer.role = 'mentee' then 'pending'
           when a.target_mentor_id is not null then 'requested'
           else 'open' end as section
    from public.users viewer
    join public.appointments a on (
      (viewer.role = 'mentee' and a.mentee_id = viewer.id)
      or (viewer.role = 'mentor' and (
        (a.status = 'pending' and (a.target_mentor_id is null or a.target_mentor_id = viewer.id)
          and (a.target_mentor_id = viewer.id or a.topic = 'Other' or a.topic = any(viewer.specialties)))
        or exists (select 1 from public.participating_mentors mine
                   where mine.appointment_id = a.id and mine.mentor_id = viewer.id)
      ))
    )
    join public.users student on student.id = a.mentee_id
    left join public.participating_mentors pm on pm.appointment_id = a.id and pm.is_primary
    left join public.users lead on lead.id = pm.mentor_id
    left join public.session_logs logs on logs.appointment_id = a.id
    left join public.appointment_flags flags on flags.appointment_id = a.id
    where viewer.id = (select auth.uid())
  ) item;
$$;

commit;
