-- Murid mengirim jawaban pilihan ganda; nilai dihitung di database
-- sehingga kunci jawaban tidak pernah dikirim ke browser.
create function public.kirim_jawaban(p_soal_set_id uuid, p_jawaban jsonb)
returns table (benar int, total int, skor int)
language plpgsql security definer set search_path = '' as $$
declare
  s record;
  v_benar int;
  v_total int;
  v_skor int;
begin
  if auth.uid() is null then raise exception 'BELUM_MASUK'; end if;

  select ss.dibuka_pada, ss.ditutup_pada, m.halaqah_id into s
    from public.soal_set ss join public.materi m on m.id = ss.materi_id
   where ss.id = p_soal_set_id;
  if not found or not exists (
    select 1 from public.anggota_halaqah a where a.halaqah_id = s.halaqah_id and a.murid_id = auth.uid()
  ) then
    raise exception 'BUKAN_ANGGOTA';
  end if;
  if now() < s.dibuka_pada then raise exception 'BELUM_DIBUKA'; end if;
  if now() >= s.ditutup_pada then raise exception 'SUDAH_DITUTUP'; end if;
  if exists (select 1 from public.jawaban j where j.soal_set_id = p_soal_set_id and j.murid_id = auth.uid()) then
    raise exception 'SUDAH_DIKERJAKAN';
  end if;

  select count(*), count(*) filter (where (coalesce(p_jawaban, '{}'::jsonb) ->> q.id::text) = q.kunci::text)
    into v_total, v_benar
    from public.soal q where q.soal_set_id = p_soal_set_id;
  if v_total = 0 then raise exception 'SOAL_KOSONG'; end if;
  v_skor := round(v_benar * 100.0 / v_total);

  begin
    insert into public.jawaban (soal_set_id, murid_id, jawaban, benar, total, skor)
    values (p_soal_set_id, auth.uid(), coalesce(p_jawaban, '{}'::jsonb), v_benar, v_total, v_skor);
  exception when unique_violation then
    raise exception 'SUDAH_DIKERJAKAN';
  end;

  return query select v_benar, v_total, v_skor;
end $$;

revoke execute on function public.kirim_jawaban(uuid, jsonb) from public, anon;
grant execute on function public.kirim_jawaban(uuid, jsonb) to authenticated;
