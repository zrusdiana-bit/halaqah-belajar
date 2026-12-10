export default function LayoutAuth({ children }: { children: React.ReactNode }) {
  return (
    <main className="mx-auto flex min-h-dvh max-w-sm flex-col justify-center px-4 py-8">
      <div className="mb-6 text-center">
        <p className="text-3xl" aria-hidden>
          📖
        </p>
        <p className="text-lg font-bold text-hijau-800">Halaqah Belajar</p>
      </div>
      {children}
    </main>
  );
}
