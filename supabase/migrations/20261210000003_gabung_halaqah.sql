-- Murid bergabung ke halaqah dengan kode yang dibagikan Ustadz
create function public.gabung_halaqah(p_kode text)
returns table (halaqah_id uuid, nama text, masjid text)
language plpgsql security definer set search_path = '' as $$
declare
  h record;
  k text := upper(regexp_replace(coalesce(p_kode, ''), '[\s-]', '', 'g'));
begin
  if auth.uid() is null then raise exception 'BELUM_MASUK'; end if;
  select q.id, q.nama, m.nama as masjid into h
    from public.halaqah q join public.masjid m on m.id = q.masjid_id
   where q.kode = k;
  if not found then raise exception 'KODE_TIDAK_DITEMUKAN'; end if;
  insert into public.anggota_halaqah (halaqah_id, murid_id) values (h.id, auth.uid())
    on conflict do nothing;
  return query select h.id, h.nama, h.masjid;
end $$;

revoke execute on function public.gabung_halaqah(text) from public, anon;
grant execute on function public.gabung_halaqah(text) to authenticated;
