import { createServerClient } from "@supabase/ssr";
import { NextResponse, type NextRequest } from "next/server";

const RUTE_PUBLIK = ["/masuk", "/daftar", "/lupa-sandi", "/auth", "/kelas"];

export async function perbaruiSesi(request: NextRequest) {
  let response = NextResponse.next({ request });
  const supabase = createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    {
      cookies: {
        getAll() {
          return request.cookies.getAll();
        },
        setAll(daftar) {
          daftar.forEach(({ name, value }) => request.cookies.set(name, value));
          response = NextResponse.next({ request });
          daftar.forEach(({ name, value, options }) => response.cookies.set(name, value, options));
        },
      },
    },
  );

  const {
    data: { user },
  } = await supabase.auth.getUser();
  const path = request.nextUrl.pathname;
  const publik = RUTE_PUBLIK.some((r) => path === r || path.startsWith(r + "/"));

  if (!user && !publik) {
    const url = request.nextUrl.clone();
    url.pathname = "/masuk";
    url.search = path !== "/" ? `?lanjut=${encodeURIComponent(path)}` : "";
    return NextResponse.redirect(url);
  }
  if (user && (path === "/masuk" || path === "/daftar")) {
    const url = request.nextUrl.clone();
    url.pathname = "/beranda";
    url.search = "";
    return NextResponse.redirect(url);
  }
  return response;
}
