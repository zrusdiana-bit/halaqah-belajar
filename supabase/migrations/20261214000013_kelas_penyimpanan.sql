-- Penyimpanan PDF materi kelas online (hanya di Supabase; dilewati oleh uji lokal).
-- Berkas disimpan sebagai <sesi_id>/<nama>.pdf. Semua murid terdaftar boleh membaca, hanya admin yang mengunggah.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('kelas', 'kelas', false, 20971520, array['application/pdf'])
on conflict (id) do nothing;

create policy kelas_pdf_baca on storage.objects for select to authenticated
  using (bucket_id = 'kelas' and (public.is_admin() or exists (select 1 from public.ko_peserta p where p.id = auth.uid())));

create policy kelas_pdf_admin_tambah on storage.objects for insert to authenticated
  with check (bucket_id = 'kelas' and public.is_admin());

create policy kelas_pdf_admin_ubah on storage.objects for update to authenticated
  using (bucket_id = 'kelas' and public.is_admin());

create policy kelas_pdf_admin_hapus on storage.objects for delete to authenticated
  using (bucket_id = 'kelas' and public.is_admin());
