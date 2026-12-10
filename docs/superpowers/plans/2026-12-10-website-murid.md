# Website Belajar Murid — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A free, mobile-first website where students log in, fill in their own data, log murajaah, see their halaqah's schedule and materials, take multiple-choice reflection quizzes and see their scores; the ustadz (admin) manages everything.

**Architecture:** Next.js App Router (server components + server actions) talks to Supabase (Auth, Postgres, Storage). All authorization lives in Postgres Row Level Security; quiz submission and joining a halaqah go through `SECURITY DEFINER` RPCs so answer keys and halaqah codes never reach the browser. Hosted on Vercel free tier.

**Tech Stack:** Next.js 15 + TypeScript, Tailwind CSS, `@supabase/supabase-js` + `@supabase/ssr`, Supabase CLI (migrations, pgTAP via `supabase test db`), Vitest, Playwright (smoke only).

**Spec:** `/mnt/project-files/website-murid/rancangan-website-murid.md`

## Global Constraints

- Free tier only: Supabase Free, Vercel Hobby. No paid services or paid APIs.
- All UI copy in Bahasa Indonesia. Times shown and entered in WIB (`Asia/Jakarta`).
- Mobile-first: every page usable at 360px width.
- Login: email + password (Supabase Auth), with password reset by email.
- Roles: `murid` (default on signup) and `admin`. Admin is set manually in the DB for the ustadz.
- Students join a halaqah only with its code; a student may be in more than one halaqah.
- Quizzes are multiple choice only, auto-scored 0–100, one attempt per student per set; answer key shown to the student only after `ditutup_pada`.
- Uploaded files: PDF only, max 10 MB each (keeps under 1 GB storage). Audio/video are links (YouTube/Drive).
- A student can never read another student's data.

## Review Focus

1. Student calling the Supabase REST API directly for another student's profile, murajaah or scores → gets zero rows (pinned in Task 2 pgTAP).
2. Student selecting `soal.kunci` before the set closes → impossible; only `soal_murid` view without the key (Task 2, Task 8).
3. Submitting twice, after `ditutup_pada`, before `dibuka_pada`, or with unanswered questions → rejected / unanswered counts as wrong (Task 8 pgTAP).
4. Halaqah code typed with lowercase or spaces, or wrong → normalized; wrong code gives a clear Indonesian error, no halaqah list leaks (Task 4).
5. Murajaah with `ayat_sampai < ayat_dari` or beyond the surah's ayat count → rejected with a clear message (Task 10).

---

## File Structure

```
supabase/migrations/0001_schema.sql        tables, enums, indexes
supabase/migrations/0002_rls.sql           RLS policies, views, helper is_admin()
supabase/migrations/0003_rpc.sql           gabung_halaqah, kirim_jawaban, buat_kode_halaqah
supabase/tests/*.sql                       pgTAP tests per area
src/lib/supabase/{server,client,middleware}.ts
src/lib/quran.ts                           114 surah names + ayat counts, validation
src/lib/waktu.ts                           WIB formatting, hari names
src/lib/csv.ts                             CSV export
src/app/(auth)/{masuk,daftar,lupa-sandi,atur-sandi}/page.tsx
src/app/(murid)/{beranda,profil,gabung,jadwal,materi,materi/[id],soal/[setId],nilai,murajaah}/page.tsx
src/app/admin/{page,masjid,halaqah/[id],murid,jadwal,materi,soal/[setId],nilai,murajaah}/page.tsx
src/components/ui/*                        Button, Input, Card, Table, Alert
tests/unit/*.test.ts                       Vitest
tests/e2e/smoke.spec.ts                    Playwright
docs/PANDUAN-PASANG.md                     step-by-step setup for the ustadz (Indonesian)
```

## Data Model (Task 2 implements; all later tasks consume)

- `profiles(id uuid pk → auth.users, role peran default 'murid', nama_lengkap text, nama_panggilan text, jenis_kelamin text check in ('L','P'), tanggal_lahir date, no_wa text, nama_wali text, no_wali text, alamat text, created_at)` — row created by trigger on `auth.users` insert.
- `masjid(id uuid, nama text not null, alamat text)`
- `halaqah(id uuid, masjid_id → masjid, nama text, kode text unique not null)` — kode: 6 chars from `ABCDEFGHJKMNPQRSTUVWXYZ23456789`.
- `anggota_halaqah(halaqah_id, murid_id, bergabung_pada) pk(halaqah_id, murid_id)`
- `jadwal(id, halaqah_id, hari smallint 0–6 (0=Ahad), jam_mulai time, jam_selesai time, tema text)`
- `pengumuman(id, halaqah_id, isi text, berlaku_sampai date)`
- `materi(id, halaqah_id, judul, tanggal date, ringkasan text, pdf_path text null, tautan_media text null)`
- `soal_set(id, materi_id, judul, dibuka_pada timestamptz, ditutup_pada timestamptz)` check `ditutup_pada > dibuka_pada`
- `soal(id, soal_set_id, urutan smallint, pertanyaan text, pilihan text[] (2–5 items), kunci smallint)` — kunci is 0-based index into pilihan.
- `jawaban(id, soal_set_id, murid_id, jawaban jsonb {soal_id: index}, benar smallint, total smallint, skor smallint 0–100, dikirim_pada)` unique(soal_set_id, murid_id)
- `murajaah(id, murid_id, tanggal date, surat smallint 1–114, ayat_dari smallint, ayat_sampai smallint, jenis text in ('ziyadah','murajaah'), penilaian text in ('lancar','kurang_lancar','ulang'), disimak boolean default false, catatan_ustadz text)`
- View `soal_murid` = soal without `kunci`, readable by members once `dibuka_pada <= now()`.
- View `kunci_murid` = (soal_id, kunci) readable by members only when `ditutup_pada < now()`.

---

### Task 1: Project scaffold

**Files:** Create `package.json`, `next.config.ts`, `tailwind.config.ts`, `src/app/layout.tsx` (`lang="id"`), `src/lib/supabase/*`, `src/lib/waktu.ts`, `tests/unit/waktu.test.ts`, `.env.example`, `.github/workflows/ci.yml`

**Produces:** `createServerClient(): SupabaseClient` (server.ts), `createBrowserClient()` (client.ts), `formatWIB(d: Date|string, pola: 'tanggal'|'jam'|'lengkap'): string`, `NAMA_HARI: readonly string[]` (`['Ahad','Senin','Selasa','Rabu','Kamis','Jumat','Sabtu']`).

- [ ] Write `waktu.test.ts`: `formatWIB('2026-12-10T10:24:00Z','jam') === '17.24'`; `formatWIB('2026-12-10T18:00:00Z','tanggal') === '11 Desember 2026'`; `NAMA_HARI[5] === 'Jumat'`.
- [ ] Run `npx vitest run tests/unit/waktu.test.ts` → FAIL.
- [ ] Implement with `Intl.DateTimeFormat('id-ID', { timeZone: 'Asia/Jakarta' })`.
- [ ] Run → PASS. `npm run build` → succeeds.
- [ ] CI runs `npm ci && npm run lint && npx vitest run && npm run build`. Commit `chore: scaffold Next.js + Supabase`.

### Task 2: Schema, RLS, and security tests

**Files:** Create `supabase/migrations/0001_schema.sql`, `0002_rls.sql`, `supabase/tests/rls.test.sql`, `supabase/seed.sql`

**Produces:** tables/views in Data Model; `is_admin(): boolean` (SECURITY DEFINER, stable); `is_anggota(h uuid): boolean`.

Policies: profiles — self select/update, admin all (role column not updatable by self). anggota_halaqah — self select, admin all; no direct insert by murid (RPC only). jadwal/pengumuman/materi/soal_set — select if `is_anggota(halaqah_id)` (via materi for soal_set), write admin. soal — admin only. jawaban — self select, admin select; no direct insert (RPC only). murajaah — self all except `disimak`/`catatan_ustadz` (trigger resets them on murid update), admin all. Storage bucket `materi` (private): read if anggota of the materi's halaqah, write admin; `application/pdf`, 10 MB.

- [ ] Write pgTAP `rls.test.sql` with two murid (A in halaqah 1, B in halaqah 2) and one admin: A sees 1 profile row (own); A sees 0 of B's murajaah and jawaban; A sees jadwal/materi of halaqah 1 only; A `select kunci from soal` → 0 rows / permission denied; A cannot `update profiles set role='admin'`; A cannot insert into anggota_halaqah or jawaban; admin sees all.
- [ ] `supabase start && supabase test db` → FAIL.
- [ ] Write migrations.
- [ ] `supabase db reset && supabase test db` → PASS. Commit `feat(db): schema and RLS`.

### Task 3: Auth pages

**Files:** `src/app/(auth)/*`, `src/middleware.ts`, `src/lib/supabase/middleware.ts`, `tests/e2e/smoke.spec.ts`

**Produces:** route guards — unauthenticated → `/masuk`; `/admin/*` requires `is_admin`; after login murid → `/beranda`, admin → `/admin`; murid with empty `nama_lengkap` → `/profil`.

- [ ] Playwright smoke: visiting `/beranda` logged out redirects to `/masuk`; daftar form shows "Kata sandi minimal 8 karakter" for short password.
- [ ] Run → FAIL. Implement pages (daftar, masuk, lupa-sandi, atur-sandi) with Indonesian Supabase error mapping (`Invalid login credentials` → "Email atau kata sandi salah").
- [ ] Run → PASS. Commit `feat: auth`.

### Task 4: Profil murid and gabung halaqah

**Files:** `src/app/(murid)/profil`, `src/app/(murid)/gabung`, `supabase/migrations/0003_rpc.sql` (part), `supabase/tests/gabung.test.sql`, `tests/unit/kode.test.ts`, `src/lib/kode.ts`

**Produces:** `gabung_halaqah(p_kode text) returns table(halaqah_id uuid, nama text, masjid text)` — normalizes `upper(regexp_replace(p_kode,'\s','','g'))`, raises `KODE_TIDAK_DITEMUKAN` if none; idempotent if already a member. `normalisasiKode(s: string): string` in TS for the input field.

- [ ] Tests: `' ab3 k7m '` joins the halaqah with code `AB3K7M`; unknown code raises `KODE_TIDAK_DITEMUKAN`; joining twice → one row; `normalisasiKode(' ab3 k7m ') === 'AB3K7M'`.
- [ ] Run → FAIL. Implement RPC, profile form (required: nama_lengkap, jenis_kelamin, no_wa), gabung page ("Kode halaqah tidak ditemukan. Tanyakan kode kepada Ustadz.").
- [ ] Run → PASS. Commit.

### Task 5: Admin — masjid, halaqah, daftar murid

**Files:** `src/app/admin/{page,masjid,halaqah/[id],murid}`, `src/lib/csv.ts`, `tests/unit/csv.test.ts`, `0003_rpc.sql` (`buat_kode_halaqah(): text`)

**Produces:** `keCSV(baris: Record<string, unknown>[], kolom: {kunci: string, judul: string}[]): string` (UTF-8 BOM, `;` separator for Excel id-ID, quotes escaped).

- [ ] Tests: `keCSV` escapes `"` and `;`, starts with `﻿`; generated kode matches `^[A-HJ-KMNP-Z2-9]{6}$`.
- [ ] Run → FAIL. Implement CRUD (create/edit masjid, halaqah with auto kode + "buat kode baru"), murid list filterable by masjid/halaqah, unduh CSV.
- [ ] Run → PASS. Commit.

### Task 6: Jadwal and pengumuman

**Files:** `src/app/admin/jadwal`, `src/app/(murid)/{beranda,jadwal}`
- [ ] Unit test `jadwalBerikutnya(jadwal: Jadwal[], sekarang: Date): Jadwal | null` in `src/lib/jadwal.ts`: Thursday 17:24 WIB with jadwal Kamis 18:30 and Ahad 08:00 → Kamis 18:30; at Kamis 19:00 → Ahad.
- [ ] Run → FAIL → implement → PASS. Beranda shows next session per halaqah + active pengumuman (`berlaku_sampai >= today WIB`). Commit.

### Task 7: Materi and PDF upload

**Files:** `src/app/admin/materi`, `src/app/(murid)/materi`, `src/app/(murid)/materi/[id]`, `src/lib/media.ts`
- [ ] Unit test `embedYouTube(url: string): string | null` handles `youtu.be/ID`, `youtube.com/watch?v=ID`, returns null for Drive links (shown as plain link).
- [ ] Run → FAIL → implement → PASS. Upload rejects non-PDF and >10 MB with Indonesian message; murid gets signed URL (1 hour). Commit.

### Task 8: Soal pilihan ganda

**Files:** `src/app/admin/soal/[setId]`, `src/app/(murid)/soal/[setId]`, `0003_rpc.sql` (`kirim_jawaban`), `supabase/tests/soal.test.sql`

**Produces:** `kirim_jawaban(p_soal_set_id uuid, p_jawaban jsonb) returns table(benar int, total int, skor int)`; errors `BELUM_DIBUKA`, `SUDAH_DITUTUP`, `SUDAH_DIKERJAKAN`, `BUKAN_ANGGOTA`. Skor = `round(benar * 100.0 / total)`; unanswered = wrong.

- [ ] pgTAP: 3 of 4 correct → skor 75; 1 answered of 3, correct → 33; second submit → `SUDAH_DIKERJAKAN`; after close → `SUDAH_DITUTUP`; non-member → `BUKAN_ANGGOTA`; `kunci_murid` empty before close, populated after.
- [ ] Run → FAIL. Implement RPC; admin builder (add/reorder questions, 2–5 options, mark key, set open/close in WIB); murid page shows one-question-per-screen with progress, confirm before submit, shows score immediately.
- [ ] Run → PASS. Commit.

### Task 9: Nilai

**Files:** `src/app/(murid)/nilai`, `src/app/admin/nilai`
- [ ] Murid: list of sets (judul, materi, skor, tanggal), average; after close, review with key. Admin: matrix murid × set per halaqah, average per murid, unduh CSV (reuses `keCSV`). Admin sees "belum mengerjakan" for open sets.
- [ ] pgTAP already covers access; add Playwright step: murid submits quiz → `/nilai` shows skor. Commit.

### Task 10: Murajaah

**Files:** `src/lib/quran.ts`, `tests/unit/quran.test.ts`, `src/app/(murid)/murajaah`, `src/app/admin/murajaah`, DB check via trigger using `quran_ayat(surat smallint, jumlah smallint)` seeded table.

**Produces:** `SURAH: {no: number, nama: string, ayat: number}[]` (114 items), `validasiRentang(surat, dari, sampai): string | null` (returns Indonesian error or null).

- [ ] Tests: `SURAH.length === 114`; `SURAH[0].ayat === 7`; `SURAH[1].ayat === 286`; `validasiRentang(1, 3, 2)` → "Ayat akhir tidak boleh lebih kecil dari ayat awal"; `validasiRentang(1, 1, 8)` → "Al-Fatihah hanya 7 ayat"; DB rejects the same via trigger.
- [ ] Run → FAIL → implement → PASS. Murid: form + history + ringkasan (surat with ziyadah). Admin: list per halaqah, centang "disimak", catatan. Commit.

### Task 11: Deploy and setup guide

**Files:** `docs/PANDUAN-PASANG.md`, `README.md`
- [ ] Indonesian guide with screenshots-free numbered steps: create Supabase project (region Singapore), run `supabase db push`, set Auth redirect URLs and Indonesian email templates, make the ustadz admin (`update profiles set role='admin' where ...`), create Vercel project from GitHub, set env vars `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`.
- [ ] Verify on deployed URL: daftar → gabung → kerjakan soal → lihat nilai, on a 360px viewport. Commit.
