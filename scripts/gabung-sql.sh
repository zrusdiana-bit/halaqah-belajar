#!/usr/bin/env bash
# Menggabungkan semua migrasi menjadi satu berkas untuk ditempel di Supabase SQL Editor.
set -euo pipefail
cd "$(dirname "$0")/.."
{
  echo "-- Dibuat otomatis oleh scripts/gabung-sql.sh. Jangan diubah langsung."
  echo "-- Tempel seluruh isi berkas ini di Supabase > SQL Editor, lalu klik Run (cukup sekali)."
  for f in supabase/migrations/*.sql; do echo; echo "-- ===== $(basename "$f") ====="; cat "$f"; done
} > supabase/pasang-sekaligus.sql
