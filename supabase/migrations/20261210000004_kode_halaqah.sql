-- Kode halaqah acak 6 karakter (tanpa huruf/angka yang mirip: I, L, O, 0, 1)
create function public.buat_kode_halaqah() returns text
language plpgsql volatile set search_path = '' as $$
declare
  huruf constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  k text;
begin
  loop
    k := '';
    for i in 1..6 loop
      k := k || substr(huruf, 1 + floor(random() * length(huruf))::int, 1);
    end loop;
    exit when not exists (select 1 from public.halaqah where kode = k);
  end loop;
  return k;
end $$;

alter table public.halaqah alter column kode set default public.buat_kode_halaqah();
