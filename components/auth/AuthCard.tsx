export function AuthCard({ title, subtitle, children }: { title: string; subtitle?: string; children: React.ReactNode }) {
  return (
    <div className="rounded-3xl border border-cream-200 bg-white p-6 shadow-card sm:p-9">
      <h1 className="text-2xl font-bold text-espresso-900">{title}</h1>
      {subtitle ? <p className="mt-2 text-sm text-charcoal-500">{subtitle}</p> : null}
      <div className="mt-7">{children}</div>
    </div>
  );
}
