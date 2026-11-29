-- A user can receive a refresh even when a cancelled request is no longer readable.
create table public.appointment_updates (
  user_id uuid primary key references public.users(id) on delete cascade,
  changed_at timestamptz not null
);
alter table public.appointment_updates enable row level security;
revoke all on public.appointment_updates from public,anon,authenticated;
grant select on public.appointment_updates to authenticated;
create policy own_updates on public.appointment_updates for select to authenticated using(user_id=(select auth.uid()));
alter publication supabase_realtime add table public.appointment_updates;

create function private.notify_appointment_update() returns trigger
language plpgsql security definer set search_path='' as $$
declare previous public.appointments;
begin
  if tg_op='UPDATE' then previous:=old; end if;
  insert into public.appointment_updates(user_id,changed_at)
  select u.id,clock_timestamp() from public.users u
  where u.id=new.mentee_id
    or exists(select 1 from public.participating_mentors p where p.appointment_id=new.id and p.mentor_id=u.id)
    or (u.role='mentor' and (
      (new.status='pending' and (new.target_mentor_id=u.id or (new.target_mentor_id is null and (new.topic='Other' or new.topic=any(u.specialties)))))
      or (previous.status='pending' and (previous.target_mentor_id=u.id or (previous.target_mentor_id is null and (previous.topic='Other' or previous.topic=any(u.specialties)))))
    ))
  order by u.id
  on conflict(user_id) do update set changed_at=excluded.changed_at;
  return new;
end $$;
revoke all on function private.notify_appointment_update() from public,anon,authenticated;
create trigger notify_appointment_update after insert or update on public.appointments
for each row execute function private.notify_appointment_update();
