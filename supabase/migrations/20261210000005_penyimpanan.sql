-- Penyimpanan PDF bahan kajian (hanya di Supabase; dilewati oleh uji lokal).
-- Berkas disimpan di folder bernama id halaqah: <halaqah_id>/<nama>.pdf
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('materi', 'materi', false, 10485760, array['application/pdf'])
on conflict (id) do nothing;

create policy materi_pdf_baca on storage.objects for select to authenticated
  using (bucket_id = 'materi' and public.is_anggota(((storage.foldername(name))[1])::uuid));

create policy materi_pdf_admin_tambah on storage.objects for insert to authenticated
  with check (bucket_id = 'materi' and public.is_admin());

create policy materi_pdf_admin_ubah on storage.objects for update to authenticated
  using (bucket_id = 'materi' and public.is_admin());

create policy materi_pdf_admin_hapus on storage.objects for delete to authenticated
  using (bucket_id = 'materi' and public.is_admin());
