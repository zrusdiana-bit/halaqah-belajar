-- Tiruan minimal lingkungan Supabase untuk menguji migrasi di Postgres biasa.
-- TIDAK dijalankan di Supabase sungguhan.
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin bypassrls; end if;
end $$;

create schema if not exists auth;
create table if not exists auth.users (
  id uuid primary key default gen_random_uuid(),
  email text,
  raw_user_meta_data jsonb default '{}'::jsonb
);
create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub', '')::uuid
$$;
grant usage on schema auth to anon, authenticated, service_role;
grant execute on function auth.uid() to anon, authenticated, service_role;

grant usage on schema public to anon, authenticated, service_role;
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public grant all on sequences to anon, authenticated, service_role;
alter default privileges in schema public grant execute on functions to anon, authenticated, service_role;

-- Alat bantu uji
create schema if not exists uji;
grant usage on schema uji to anon, authenticated;
create or replace function uji.cek(nama text, kondisi boolean) returns void language plpgsql as $$
begin
  if kondisi is distinct from true then raise exception 'GAGAL: %', nama; end if;
  raise notice 'ok: %', nama;
end $$;
create or replace function uji.harus_gagal(nama text, perintah text, pola text) returns void language plpgsql as $$
begin
  begin
    execute perintah;
  exception when others then
    if sqlerrm ilike '%' || pola || '%' then raise notice 'ok: %', nama; return; end if;
    raise exception 'GAGAL: % (galat lain: %)', nama, sqlerrm;
  end;
  raise exception 'GAGAL: % (perintah berhasil, seharusnya gagal)', nama;
end $$;
create or replace function uji.jumlah(perintah text) returns bigint language plpgsql as $$
declare n bigint;
begin execute 'select count(*) from (' || perintah || ') x' into n; return n; end $$;
grant execute on all functions in schema uji to anon, authenticated;
