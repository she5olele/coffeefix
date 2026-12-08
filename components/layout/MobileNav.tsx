"use client";
import Link from "next/link";
import { useEffect, useState } from "react";
import { usePathname } from "next/navigation";

type Item = { href: string; label: string };

/** Hamburger menu for small screens. Closes on navigation and on Escape. */
export function MobileNav({ items, menuLabel, closeLabel, footer }: {
  items: Item[]; menuLabel: string; closeLabel: string; footer?: React.ReactNode;
}) {
  const [open, setOpen] = useState(false);
  const pathname = usePathname();
  useEffect(() => setOpen(false), [pathname]);
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && setOpen(false);
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, []);

  return (
    <div className="lg:hidden">
      <button
        type="button"
        aria-expanded={open}
        aria-controls="mobile-menu"
        aria-label={open ? closeLabel : menuLabel}
        onClick={() => setOpen((v) => !v)}
        className="inline-flex h-10 w-10 items-center justify-center rounded-lg text-espresso-800 hover:bg-cream-100"
      >
        <svg viewBox="0 0 24 24" className="h-6 w-6" aria-hidden="true">
          {open ? (
            <path d="M6 6l12 12M18 6L6 18" stroke="currentColor" strokeWidth="2" strokeLinecap="round" />
          ) : (
            <path d="M4 7h16M4 12h16M4 17h16" stroke="currentColor" strokeWidth="2" strokeLinecap="round" />
          )}
        </svg>
      </button>
      {open ? (
        <div id="mobile-menu" className="absolute inset-x-0 top-full z-40 border-b border-cream-200 bg-cream-50 shadow-card">
          <nav className="mx-auto flex max-w-7xl flex-col px-4 py-3">
            {items.map((i) => (
              <Link
                key={i.href}
                href={i.href}
                aria-current={pathname === i.href ? "page" : undefined}
                className="rounded-lg px-3 py-3 text-base font-medium text-espresso-800 hover:bg-cream-100 aria-[current=page]:text-copper-600"
              >
                {i.label}
              </Link>
            ))}
            {footer ? <div className="mt-2 flex flex-wrap items-center gap-2 border-t border-cream-200 pt-3">{footer}</div> : null}
          </nav>
        </div>
      ) : null}
    </div>
  );
}
