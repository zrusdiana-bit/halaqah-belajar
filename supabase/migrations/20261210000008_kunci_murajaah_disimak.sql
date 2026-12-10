-- Setelah disimak Ustadz, catatan murajaah tidak bisa diubah atau dihapus murid.
drop policy murajaah_ubah on public.murajaah;
drop policy murajaah_hapus on public.murajaah;

create policy murajaah_ubah on public.murajaah for update to authenticated
  using ((murid_id = auth.uid() and not disimak) or public.is_admin())
  with check (murid_id = auth.uid() or public.is_admin());
create policy murajaah_hapus on public.murajaah for delete to authenticated
  using ((murid_id = auth.uid() and not disimak) or public.is_admin());
