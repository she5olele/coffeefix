export function PageHeader({ title, intro, children }: { title: string; intro?: string; children?: React.ReactNode }) {
  return (
    <section className="border-b border-cream-200 bg-cream-100">
      <div className="mx-auto max-w-7xl px-4 py-14 sm:px-6 sm:py-18">
        <h1 className="max-w-3xl text-3xl font-bold leading-tight text-espresso-900 sm:text-4xl">{title}</h1>
        {intro ? <p className="mt-4 max-w-2xl text-lg leading-8 text-charcoal-700">{intro}</p> : null}
        {children}
      </div>
    </section>
  );
}

export function Section({ children, className = "" }: { children: React.ReactNode; className?: string }) {
  return <section className={`mx-auto max-w-7xl px-4 py-14 sm:px-6 ${className}`}>{children}</section>;
}
