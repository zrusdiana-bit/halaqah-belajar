import Link from "next/link";
import type { ComponentProps, ReactNode } from "react";

const gayaTombol = {
  utama: "bg-hijau-700 text-white hover:bg-hijau-800",
  kedua: "bg-white text-hijau-800 border border-hijau-700 hover:bg-hijau-50",
  bahaya: "bg-red-600 text-white hover:bg-red-700",
};

export function Button({
  varian = "utama",
  className = "",
  ...props
}: ComponentProps<"button"> & { varian?: keyof typeof gayaTombol }) {
  return (
    <button
      className={`inline-flex min-h-11 items-center justify-center rounded-lg px-4 py-2 font-medium disabled:opacity-50 ${gayaTombol[varian]} ${className}`}
      {...props}
    />
  );
}

export function TautanTombol({
  varian = "utama",
  className = "",
  ...props
}: ComponentProps<typeof Link> & { varian?: keyof typeof gayaTombol }) {
  return (
    <Link
      className={`inline-flex min-h-11 items-center justify-center rounded-lg px-4 py-2 font-medium ${gayaTombol[varian]} ${className}`}
      {...props}
    />
  );
}

export function Field({ label, children, petunjuk }: { label: string; children: ReactNode; petunjuk?: string }) {
  return (
    <label className="block space-y-1">
      <span className="text-sm font-medium text-stone-700">{label}</span>
      {children}
      {petunjuk && <span className="block text-xs text-stone-500">{petunjuk}</span>}
    </label>
  );
}

const gayaInput =
  "w-full min-h-11 rounded-lg border border-stone-300 bg-white px-3 py-2 text-base focus:border-hijau-700 focus:outline-none focus:ring-2 focus:ring-hijau-100";

export function Input(props: ComponentProps<"input">) {
  return <input {...props} className={`${gayaInput} ${props.className ?? ""}`} />;
}

export function Select(props: ComponentProps<"select">) {
  return <select {...props} className={`${gayaInput} ${props.className ?? ""}`} />;
}

export function Textarea(props: ComponentProps<"textarea">) {
  return <textarea {...props} className={`${gayaInput} ${props.className ?? ""}`} />;
}

export function Card({ children, className = "" }: { children: ReactNode; className?: string }) {
  return <div className={`rounded-xl border border-stone-200 bg-white p-4 shadow-sm ${className}`}>{children}</div>;
}

export function Alert({ jenis = "info", children }: { jenis?: "info" | "galat" | "sukses"; children: ReactNode }) {
  const gaya = {
    info: "bg-sky-50 text-sky-900 border-sky-200",
    galat: "bg-red-50 text-red-900 border-red-200",
    sukses: "bg-hijau-50 text-hijau-800 border-hijau-100",
  }[jenis];
  return (
    <div role={jenis === "galat" ? "alert" : "status"} className={`rounded-lg border p-3 text-sm ${gaya}`}>
      {children}
    </div>
  );
}

export function Judul({ children, sub }: { children: ReactNode; sub?: ReactNode }) {
  return (
    <div className="mb-4">
      <h1 className="text-xl font-bold text-hijau-800">{children}</h1>
      {sub && <p className="text-sm text-stone-600">{sub}</p>}
    </div>
  );
}

export function Tabel({ kepala, children }: { kepala: string[]; children: ReactNode }) {
  return (
    <div className="overflow-x-auto rounded-lg border border-stone-200 bg-white">
      <table className="w-full text-left text-sm">
        <thead className="bg-stone-100 text-stone-700">
          <tr>
            {kepala.map((k) => (
              <th key={k} className="whitespace-nowrap px-3 py-2 font-semibold">
                {k}
              </th>
            ))}
          </tr>
        </thead>
        <tbody className="divide-y divide-stone-100">{children}</tbody>
      </table>
    </div>
  );
}
