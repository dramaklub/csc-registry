begin;
create extension if not exists pg_net;
create table if not exists private.request_devices (
  token text primary key,
  user_id uuid not null references auth.users on delete cascade
);
create index if not exists request_devices_user on private.request_devices(user_id);
revoke all on private.request_devices from public, anon, authenticated;

create or replace function public.register_request_device(device_token text)
returns void language plpgsql security definer set search_path='' as $$
begin
  if auth.uid() is null or length(device_token) not between 20 and 4096 then
    raise exception 'Invalid device registration';
  end if;
  insert into private.request_devices values(device_token,auth.uid())
    on conflict(token) do update set user_id=excluded.user_id;
end $$;
create or replace function public.unregister_request_device(device_token text)
returns void language sql security definer set search_path='' as $$
  delete from private.request_devices where user_id=auth.uid() and token=device_token;
$$;
revoke all on function public.register_request_device(text), public.unregister_request_device(text) from public,anon;
grant execute on function public.register_request_device(text), public.unregister_request_device(text) to authenticated;

do $$ begin
  if not exists(select from vault.decrypted_secrets where name='request_push_webhook') then
    perform vault.create_secret(gen_random_uuid()::text || gen_random_uuid()::text,'request_push_webhook');
  end if;
end $$;
create or replace function private.dispatch_request_push()
returns trigger language plpgsql security definer set search_path='' as $$
begin
  if (tg_op='INSERT' and new.status='pending') or
     (tg_op='UPDATE' and old.status='pending' and new.status='accepted') then
    perform net.http_post(
      url:='https://dpbfgyhsshoosaolniqb.supabase.co/functions/v1/request-push',
      headers:=jsonb_build_object('Content-Type','application/json','x-request-hook',
        (select decrypted_secret from vault.decrypted_secrets where name='request_push_webhook')),
      body:=jsonb_build_object('id',new.id,'event',new.status),
      timeout_milliseconds:=30000);
  end if;
  return new;
end $$;
drop trigger if exists dispatch_request_push on public.appointments;
create trigger dispatch_request_push after insert or update of status on public.appointments
for each row execute function private.dispatch_request_push();
revoke all on function private.dispatch_request_push() from public,anon,authenticated;

create or replace function public.request_push_targets(hook text, room uuid, event_name text)
returns table(token text, recipient uuid, targeted boolean)
language sql security definer set search_path='' as $$
  select d.token,d.user_id,a.target_mentor_id is not null
  from public.appointments a join private.request_devices d on true
  join public.users u on u.id=d.user_id
  where a.id=room and hook=(select decrypted_secret from vault.decrypted_secrets where name='request_push_webhook')
    and a.status=event_name and (
      (event_name='accepted' and a.mentee_id=u.id) or
      (event_name='pending' and u.role='mentor' and u.id<>a.mentee_id
       and (a.target_mentor_id is null or a.target_mentor_id=u.id))
    );
$$;
revoke all on function public.request_push_targets(text,uuid,text) from public,anon,authenticated;
grant execute on function public.request_push_targets(text,uuid,text) to service_role;
commit;
