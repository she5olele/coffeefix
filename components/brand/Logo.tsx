import Link from "next/link";

/** Original CoffeeFix mark: a cup whose steam forms a wrench-like loop. */
export function LogoMark({ className = "h-8 w-8" }: { className?: string }) {
  return (
    <svg viewBox="0 0 40 40" className={className} aria-hidden="true">
      <rect width="40" height="40" rx="11" fill="#3b1178" />
      <path d="M10 18h16v6a7 7 0 0 1-7 7h-2a7 7 0 0 1-7-7v-6Z" fill="#f4edff" />
      <path d="M26 20h2.5a3 3 0 0 1 0 6H26" fill="none" stroke="#f4edff" strokeWidth="2.2" strokeLinecap="round" />
      <path d="M15 14c0-2 2-2.5 2-4.5M20 14c0-2 2-2.5 2-4.5" fill="none" stroke="#a855f7" strokeWidth="2.2" strokeLinecap="round" />
      <circle cx="18" cy="24" r="2.2" fill="#9333ea" />
    </svg>
  );
}

export function Logo({ name, href = "/" }: { name: string; href?: string }) {
  return (
    <Link href={href} className="inline-flex items-center gap-2.5 font-bold text-espresso-900">
      <LogoMark />
      <span className="text-lg tracking-tight">{name}</span>
    </Link>
  );
}
