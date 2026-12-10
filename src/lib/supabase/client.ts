import { createBrowserClient as buatKlien } from "@supabase/ssr";

export function createBrowserClient() {
  return buatKlien(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!);
}
