"use client";

import { useState, useTransition } from "react";
import Link from "next/link";
import { Alert, Button, Card } from "@/components/ui";
import { HURUF_PILIHAN } from "@/lib/soal";
import { kirimJawaban, type HasilKirim } from "./actions";

type Soal = { id: string; pertanyaan: string; pilihan: string[] };

export function Kuis({ setId, soal }: { setId: string; soal: Soal[] }) {
  const [ke, setKe] = useState(0);
  const [jawaban, setJawaban] = useState<Record<string, number>>({});
  const [konfirmasi, setKonfirmasi] = useState(false);
  const [hasil, setHasil] = useState<HasilKirim | null>(null);
  const [menunggu, mulai] = useTransition();

  if (hasil?.skor != null) {
    return (
      <Card className="text-center">
        <p className="text-sm text-stone-600">Nilai Anda</p>
        <p className="my-2 text-5xl font-bold text-hijau-700">{hasil.skor}</p>
        <p className="mb-4">
          {hasil.benar} dari {hasil.total} jawaban benar. {hasil.skor >= 80 ? "Masya Allah, barakallahu fiik!" : "Semangat terus belajarnya!"}
        </p>
        <p className="mb-4 text-xs text-stone-500">Kunci jawaban bisa dilihat setelah waktu soal ditutup.</p>
        <Link href="/nilai" className="text-hijau-700 underline">
          Lihat semua nilai
        </Link>
      </Card>
    );
  }

  const q = soal[ke];
  const terjawab = Object.keys(jawaban).length;
  const kosong = soal.length - terjawab;

  function kirim() {
    mulai(async () => {
      const h = await kirimJawaban(setId, jawaban);
      setHasil(h);
      setKonfirmasi(false);
    });
  }

  return (
    <div>
      <div className="mb-3 flex items-center justify-between text-sm text-stone-600">
        <span>
          Soal {ke + 1} dari {soal.length}
        </span>
        <span>{terjawab} terjawab</span>
      </div>
      <div className="mb-4 h-2 rounded bg-stone-200">
        <div className="h-2 rounded bg-hijau-600 transition-all" style={{ width: `${(terjawab / soal.length) * 100}%` }} />
      </div>

      {hasil?.galat && (
        <div className="mb-3">
          <Alert jenis="galat">{hasil.galat}</Alert>
        </div>
      )}

      <Card>
        <p className="mb-4 text-lg font-medium">{q.pertanyaan}</p>
        <div className="space-y-2" role="radiogroup" aria-label={`Pilihan soal ${ke + 1}`}>
          {q.pilihan.map((p, i) => {
            const dipilih = jawaban[q.id] === i;
            return (
              <button
                key={i}
                type="button"
                role="radio"
                aria-checked={dipilih}
                onClick={() => setJawaban({ ...jawaban, [q.id]: i })}
                className={`flex w-full items-start gap-3 rounded-lg border p-3 text-left ${
                  dipilih ? "border-hijau-700 bg-hijau-50 font-medium" : "border-stone-300 bg-white"
                }`}
              >
                <span className={`flex size-7 shrink-0 items-center justify-center rounded-full border ${dipilih ? "border-hijau-700 bg-hijau-700 text-white" : "border-stone-400"}`}>
                  {HURUF_PILIHAN[i]}
                </span>
                <span className="pt-0.5">{p}</span>
              </button>
            );
          })}
        </div>
      </Card>

      <div className="mt-4 flex gap-2">
        <Button varian="kedua" className="flex-1" disabled={ke === 0} onClick={() => setKe(ke - 1)}>
          ← Sebelumnya
        </Button>
        {ke < soal.length - 1 ? (
          <Button className="flex-1" onClick={() => setKe(ke + 1)}>
            Berikutnya →
          </Button>
        ) : (
          <Button className="flex-1" onClick={() => setKonfirmasi(true)}>
            Selesai
          </Button>
        )}
      </div>

      <div className="mt-4 flex flex-wrap gap-1">
        {soal.map((s, i) => (
          <button
            key={s.id}
            type="button"
            onClick={() => setKe(i)}
            aria-label={`Ke soal ${i + 1}`}
            className={`size-9 rounded text-sm ${i === ke ? "ring-2 ring-hijau-700" : ""} ${s.id in jawaban ? "bg-hijau-600 text-white" : "bg-stone-200"}`}
          >
            {i + 1}
          </button>
        ))}
      </div>

      {konfirmasi && (
        <div className="fixed inset-0 z-20 flex items-end justify-center bg-black/40 p-4 sm:items-center" role="dialog" aria-modal>
          <Card className="w-full max-w-sm">
            <p className="mb-2 font-semibold">Kirim jawaban?</p>
            <p className="mb-4 text-sm text-stone-600">
              {kosong > 0
                ? `Masih ada ${kosong} soal yang belum dijawab dan akan dihitung salah. `
                : "Semua soal sudah dijawab. "}
              Jawaban hanya bisa dikirim satu kali.
            </p>
            <div className="flex gap-2">
              <Button varian="kedua" className="flex-1" onClick={() => setKonfirmasi(false)} disabled={menunggu}>
                Periksa lagi
              </Button>
              <Button className="flex-1" onClick={kirim} disabled={menunggu}>
                {menunggu ? "Mengirim…" : "Kirim"}
              </Button>
            </div>
          </Card>
        </div>
      )}
    </div>
  );
}
