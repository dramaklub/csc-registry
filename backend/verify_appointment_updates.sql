begin;
do $test$
declare
  mentor uuid:=gen_random_uuid(); student uuid:=gen_random_uuid(); room uuid;
  prior timestamptz;
begin
  insert into auth.users(id,email) select id,id::text||'@example.invalid' from unnest(array[mentor,student]) id;
  set local role authenticated;
  perform set_config('request.jwt.claim.sub',mentor::text,true);
  perform public.complete_onboarding('mentor');
  perform set_config('request.jwt.claim.sub',student::text,true);
  perform public.complete_onboarding('mentee');
  room:=public.appointment_action('create',jsonb_build_object('topic','Other','custom_topic','Notification test','target_mentor_id',mentor));
  perform set_config('request.jwt.claim.sub',mentor::text,true);
  select changed_at into strict prior from public.appointment_updates where user_id=mentor;
  perform set_config('request.jwt.claim.sub',student::text,true);
  perform public.appointment_action('cancel',jsonb_build_object('appointment_id',room));
  perform set_config('request.jwt.claim.sub',mentor::text,true);
  if not exists(select from public.appointment_updates where user_id=mentor and changed_at>prior)
    or public.appointment_detail(room) is not null or exists(select from public.appointment_updates where user_id=student)
    then raise exception 'Cancellation notification or visibility incorrect'; end if;
  perform set_config('request.jwt.claim.sub',student::text,true);
  room:=public.appointment_action('create',jsonb_build_object('topic','Other','custom_topic','Notification test'));
  perform set_config('request.jwt.claim.sub',mentor::text,true);
  perform public.appointment_action('claim',jsonb_build_object('appointment_id',room));
  select changed_at into strict prior from public.appointment_updates where user_id=mentor;
  perform set_config('request.jwt.claim.sub',student::text,true);
  perform public.appointment_action('ready',jsonb_build_object('appointment_id',room));
  perform set_config('request.jwt.claim.sub',mentor::text,true);
  if not exists(select from public.appointment_updates where user_id=mentor and changed_at>prior)
    or not (public.appointment_detail(room) @> '{"mentee_ready":true}') then raise exception 'Remote readiness missing'; end if;
  select changed_at into strict prior from public.appointment_updates where user_id=mentor;
  perform set_config('request.jwt.claim.sub',student::text,true);
  perform public.appointment_action('unready',jsonb_build_object('appointment_id',room));
  perform set_config('request.jwt.claim.sub',mentor::text,true);
  if not exists(select from public.appointment_updates where user_id=mentor and changed_at>prior)
    or not (public.appointment_detail(room) @> '{"mentee_ready":false}') then raise exception 'Remote readiness reversal missing'; end if;
end $test$;
rollback;
select 'Cancellation and readiness notification checks passed' result;
