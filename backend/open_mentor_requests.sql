-- Apply after session_clock.sql. Preserve the installed versions of the
-- lifecycle and feed functions, including their existing return fields.
begin;
do $migration$
declare
  change record;
  definition text;
begin
  for change in select * from (values
    ('private.can_view(uuid)'::regprocedure,
     $old$ and (a.target_mentor_id=u.id or a.topic='Other' or a.topic=any(u.specialties))$old$, ''),
    ('private.appointment_action(text,jsonb)'::regprocedure,
     $old$ or (a.target_mentor_id is null and not exists(select 1 from public.users where id=uid and (a.topic='Other' or a.topic=any(specialties))))$old$, ''),
    ('public.appointment_feed()'::regprocedure,
     $old$and (a.target_mentor_id = viewer.id or a.topic = 'Other' or a.topic = any(viewer.specialties))$old$, ''),
    ('private.notify_appointment_update()'::regprocedure,
     $old$(new.target_mentor_id is null and (new.topic='Other' or new.topic=any(u.specialties)))$old$, 'new.target_mentor_id is null'),
    ('private.notify_appointment_update()'::regprocedure,
     $old$(previous.target_mentor_id is null and (previous.topic='Other' or previous.topic=any(u.specialties)))$old$, 'previous.target_mentor_id is null')
  ) as changes(fn, old_clause, new_clause)
  loop
    definition := pg_get_functiondef(change.fn);
    if strpos(definition, change.old_clause) > 0 then
      execute replace(definition, change.old_clause, change.new_clause);
    end if;
  end loop;
  -- Fail atomically if a differently formatted installed function still gates
  -- the lobby by expertise. Re-running an already applied migration is safe.
  if exists (select 1 from unnest(array[
    'private.can_view(uuid)'::regprocedure, 'private.appointment_action(text,jsonb)'::regprocedure,
    'public.appointment_feed()'::regprocedure, 'private.notify_appointment_update()'::regprocedure
  ]) as functions(fn) where pg_get_functiondef(fn) ilike '%specialties%') then
    raise exception 'Unexpected specialty rule in installed functions. No changes applied.';
  end if;
end $migration$;
commit;
