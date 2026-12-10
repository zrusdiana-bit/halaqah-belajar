import { NextResponse, type NextRequest } from "next/server";
import type { EmailOtpType } from "@supabase/supabase-js";
import { createServerClient } from "@/lib/supabase/server";

// Tujuan tautan di email (konfirmasi akun dan lupa kata sandi).
export async function GET(request: NextRequest) {
  const { searchParams, origin } = request.nextUrl;
  const lanjut = searchParams.get("lanjut") ?? "/beranda";
  const tujuan = lanjut.startsWith("/") && !lanjut.startsWith("//") ? lanjut : "/beranda";
  const supabase = await createServerClient();

  const code = searchParams.get("code");
  const tokenHash = searchParams.get("token_hash");
  const type = searchParams.get("type") as EmailOtpType | null;

  const { error } = code
    ? await supabase.auth.exchangeCodeForSession(code)
    : tokenHash && type
      ? await supabase.auth.verifyOtp({ token_hash: tokenHash, type })
      : { error: new Error("tautan tidak lengkap") };

  if (error) return NextResponse.redirect(`${origin}/masuk?galat=tautan`);
  return NextResponse.redirect(`${origin}${tujuan}`);
}
