#!/usr/bin/env bash
# Menjalankan migrasi + uji SQL di Postgres lokal (PGHOST/PGUSER dari lingkungan).
set -euo pipefail
cd "$(dirname "$0")/.."
DB=${DB_UJI:-murid_uji}
psql -q -v ON_ERROR_STOP=1 -d postgres -c "drop database if exists $DB" -c "create database $DB" >/dev/null
jalan() { psql -q -X -v ON_ERROR_STOP=1 -d "$DB" "$@"; }
jalan -f supabase/tests/_shim.sql 2>/dev/null
for f in supabase/migrations/*.sql; do [[ "$f" == *_penyimpanan.sql ]] && continue; jalan -f "$f"; done
gagal=0
for t in supabase/tests/*.test.sql; do
  [ -n "${1:-}" ] && [[ "$t" != *"$1"* ]] && continue
  # tiap berkas uji: data segar di dalam transaksi yang di-rollback
  if out=$( { echo "begin;"; cat supabase/tests/_data.sql "$t"; echo "rollback;"; } | jalan 2>&1 ); then
    echo "LULUS  $t ($(grep -c 'ok:' <<<"$out") cek)"
  else
    echo "GAGAL  $t"; grep -E 'ERROR|GAGAL' <<<"$out" | head -5; gagal=1
  fi
done
exit $gagal
