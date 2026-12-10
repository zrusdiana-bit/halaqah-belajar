import type { NextRequest } from "next/server";
import { perbaruiSesi } from "@/lib/supabase/middleware";

export async function middleware(request: NextRequest) {
  return perbaruiSesi(request);
}

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico|.*\\.(?:svg|png|jpg|jpeg|gif|webp|ico)$).*)"],
};
