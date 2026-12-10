"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

export function Navigasi({ tautan }: { tautan: { href: string; label: string; ikon: string }[] }) {
  const path = usePathname();
  return (
    <nav className="fixed inset-x-0 bottom-0 z-10 border-t border-stone-200 bg-white pb-[env(safe-area-inset-bottom)] md:static md:border-0 md:bg-transparent">
      <ul className="mx-auto flex max-w-3xl justify-around md:justify-start md:gap-2">
        {tautan.map((t) => {
          const aktif = path === t.href || path.startsWith(t.href + "/");
          return (
            <li key={t.href} className="flex-1 md:flex-none">
              <Link
                href={t.href}
                className={`flex flex-col items-center gap-0.5 px-2 py-2 text-xs md:flex-row md:gap-1 md:rounded-lg md:text-sm ${
                  aktif ? "font-semibold text-hijau-700 md:bg-hijau-50" : "text-stone-600"
                }`}
              >
                <span aria-hidden className="text-lg md:text-base">
                  {t.ikon}
                </span>
                {t.label}
              </Link>
            </li>
          );
        })}
      </ul>
    </nav>
  );
}
