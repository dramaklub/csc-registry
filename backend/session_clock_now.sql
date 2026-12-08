begin;
create or replace function public.session_clock_now() returns timestamptz
language sql volatile security invoker set search_path = ''
as $$ select clock_timestamp() $$;
revoke all on function public.session_clock_now() from public, anon;
grant execute on function public.session_clock_now() to authenticated;
commit;
