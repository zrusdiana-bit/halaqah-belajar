import { Judul, Tabel, TautanTombol } from "@/components/ui";
import { PilihHalaqah } from "@/components/PilihHalaqah";
import { wajibAdmin } from "@/lib/sesi";
import { ambilMurid } from "./data";

export const metadata = { title: "Data murid — Admin" };

export default async function HalamanMurid({ searchParams }: { searchParams: Promise<{ h?: string }> }) {
  const { h } = await searchParams;
  const { supabase } = await wajibAdmin();
  const murid = await ambilMurid(supabase, h || undefined);
  return (
    <>
      <Judul sub={`${murid.length} murid`}>Data murid</Judul>
      <PilihHalaqah supabase={supabase} terpilih={h} />
      <div className="mb-3">
        <TautanTombol href={`/admin/murid/unduh${h ? `?h=${h}` : ""}`} varian="kedua" prefetch={false}>
          ⬇ Unduh Excel (CSV)
        </TautanTombol>
      </div>
      <Tabel kepala={["Nama", "L/P", "WhatsApp", "Wali", "Halaqah"]}>
        {murid.map((m) => (
          <tr key={m.id}>
            <td className="px-3 py-2">
              {m.nama_lengkap || "(belum mengisi)"}
              <div className="text-xs text-stone-500">{m.email}</div>
            </td>
            <td className="px-3 py-2">{m.jenis_kelamin}</td>
            <td className="px-3 py-2 whitespace-nowrap">
              {m.no_wa && (
                <a className="text-hijau-700 underline" href={`https://wa.me/${m.no_wa.replace(/\D/g, "").replace(/^0/, "62")}`}>
                  {m.no_wa}
                </a>
              )}
            </td>
            <td className="px-3 py-2">
              {m.nama_wali}
              {m.no_wali && <div className="text-xs text-stone-500">{m.no_wali}</div>}
            </td>
            <td className="px-3 py-2 text-xs">{m.halaqah || "—"}</td>
          </tr>
        ))}
      </Tabel>
    </>
  );
}
