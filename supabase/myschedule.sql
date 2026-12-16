-- MySchedule: orarul sincronizat între laptop și telefon.
-- Tabela nu e accesibilă direct; se citește și se scrie doar prin funcțiile de mai jos,
-- care cer cheia personală de sincronizare (minimum 16 caractere).
create table if not exists public.ms_schedule(
  sync_key text primary key check (char_length(sync_key) between 16 and 64),
  data jsonb not null,
  updated_at timestamptz not null default now());
alter table public.ms_schedule enable row level security;
revoke all on public.ms_schedule from anon, authenticated;

create or replace function public.ms_get(k text)
returns json language sql security definer set search_path = public as $$
  select json_build_object('data', s.data, 'updated_at', s.updated_at)
  from public.ms_schedule s
  where s.sync_key = k and char_length(k) >= 16
$$;

create or replace function public.ms_put(k text, d jsonb)
returns text language plpgsql security definer set search_path = public as $$
declare t timestamptz;
begin
  if char_length(k) < 16 then raise exception 'Cheia de sincronizare este prea scurtă'; end if;
  if octet_length(d::text) > 500000 then raise exception 'Orarul este prea mare'; end if;
  insert into public.ms_schedule(sync_key, data, updated_at) values (k, d, now())
  on conflict (sync_key) do update set data = excluded.data, updated_at = now()
  returning updated_at into t;
  return to_json(t) #>> '{}';
end $$;

grant execute on function public.ms_get(text) to anon;
grant execute on function public.ms_put(text, jsonb) to anon;
