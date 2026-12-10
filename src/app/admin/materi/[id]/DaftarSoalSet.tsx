// Diisi pada tahap soal.
export async function DaftarSoalSet({ materiId }: { materiId: string }) {
  return <div data-materi={materiId} />;
}
