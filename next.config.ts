import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Kelas online: halaman statis di public/kelas/index.html, dibuka di /kelas
  async rewrites() {
    return [{ source: "/kelas", destination: "/kelas/index.html" }];
  },
};

export default nextConfig;
