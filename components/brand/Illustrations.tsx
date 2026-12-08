/** Original line illustrations (no stock photos or third-party artwork).
 *  Replace with licensed equipment photography when available: see public/images/README.md. */

export function EspressoMachineArt({ className = "" }: { className?: string }) {
  return (
    <svg viewBox="0 0 420 340" className={className} role="img" aria-hidden="true">
      <defs>
        <linearGradient id="cf-body" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#f4edff" />
          <stop offset="1" stopColor="#e9ddfd" />
        </linearGradient>
      </defs>
      <ellipse cx="210" cy="312" rx="170" ry="14" fill="#1e0a42" opacity="0.25" />
      {/* cup warmer + body */}
      <rect x="62" y="40" width="296" height="22" rx="8" fill="#a855f7" />
      <rect x="52" y="62" width="316" height="190" rx="18" fill="url(#cf-body)" />
      <rect x="52" y="226" width="316" height="26" rx="10" fill="#9333ea" />
      {/* gauges */}
      <circle cx="150" cy="104" r="22" fill="#faf7ff" stroke="#4c1d95" strokeWidth="4" />
      <path d="M150 104 l12 -10" stroke="#9333ea" strokeWidth="4" strokeLinecap="round" />
      <circle cx="270" cy="104" r="22" fill="#faf7ff" stroke="#4c1d95" strokeWidth="4" />
      <path d="M270 104 l-8 -14" stroke="#9333ea" strokeWidth="4" strokeLinecap="round" />
      {/* group heads */}
      <rect x="118" y="146" width="64" height="20" rx="6" fill="#4c1d95" />
      <rect x="238" y="146" width="64" height="20" rx="6" fill="#4c1d95" />
      <rect x="126" y="166" width="48" height="12" rx="4" fill="#3b1178" />
      <rect x="246" y="166" width="48" height="12" rx="4" fill="#3b1178" />
      <rect x="174" y="168" width="52" height="8" rx="4" fill="#3b1178" />
      <rect x="294" y="168" width="52" height="8" rx="4" fill="#3b1178" />
      {/* cups */}
      <path d="M132 196h36v14a12 12 0 0 1-12 12h-12a12 12 0 0 1-12-12z" fill="#faf7ff" stroke="#4c1d95" strokeWidth="3" />
      <path d="M252 196h36v14a12 12 0 0 1-12 12h-12a12 12 0 0 1-12-12z" fill="#faf7ff" stroke="#4c1d95" strokeWidth="3" />
      <path d="M150 180v12M270 180v12" stroke="#5b21b6" strokeWidth="3" strokeLinecap="round" strokeDasharray="3 5" />
      {/* steam wand */}
      <path d="M352 120v70a10 10 0 0 1-10 10" fill="none" stroke="#4c1d95" strokeWidth="6" strokeLinecap="round" />
      {/* wrench badge */}
      <g transform="translate(332 30)">
        <circle r="30" fill="#3b1178" />
        <path d="M-9 12 L6 -3 M6 -3 a9 9 0 1 0 -3 -3 l3 3z" fill="none" stroke="#f4edff" strokeWidth="5" strokeLinecap="round" strokeLinejoin="round" />
      </g>
    </svg>
  );
}

type IconProps = { slug: string; className?: string };

/** Icon per main equipment category (falls back to a generic machine). */
export function CategoryIcon({ slug, className = "h-10 w-10" }: IconProps) {
  const common = { fill: "none", stroke: "currentColor", strokeWidth: 1.8, strokeLinecap: "round" as const, strokeLinejoin: "round" as const };
  const root = slug.split("-").slice(0, 2).join("-");
  switch (true) {
    case root.startsWith("espresso"):
      return (
        <svg viewBox="0 0 48 48" className={className} aria-hidden="true">
          <rect x="7" y="8" width="34" height="24" rx="4" {...common} />
          <path d="M7 32h34v6H7z" {...common} />
          <path d="M17 20h8M21 20v5" {...common} />
          <path d="M17 26h8v2a3 3 0 0 1-3 3h-2a3 3 0 0 1-3-3z" {...common} />
          <circle cx="33" cy="15" r="3" {...common} />
        </svg>
      );
    case root.startsWith("coffee-grinders") || root.startsWith("grinder"):
      return (
        <svg viewBox="0 0 48 48" className={className} aria-hidden="true">
          <path d="M16 6h16l-3 12H19z" {...common} />
          <rect x="14" y="18" width="20" height="16" rx="3" {...common} />
          <path d="M18 34h12l2 8H16z" {...common} />
          <circle cx="24" cy="26" r="3" {...common} />
        </svg>
      );
    case root.startsWith("water"):
      return (
        <svg viewBox="0 0 48 48" className={className} aria-hidden="true">
          <path d="M24 6c6 8 11 14 11 20a11 11 0 0 1-22 0c0-6 5-12 11-20z" {...common} />
          <path d="M18 28a6 6 0 0 0 6 6" {...common} />
        </svg>
      );
    case root.startsWith("ice"):
      return (
        <svg viewBox="0 0 48 48" className={className} aria-hidden="true">
          <path d="M10 16l14-8 14 8v16l-14 8-14-8z" {...common} />
          <path d="M10 16l14 8 14-8M24 24v16" {...common} />
        </svg>
      );
    default:
      return (
        <svg viewBox="0 0 48 48" className={className} aria-hidden="true">
          <rect x="12" y="6" width="24" height="12" rx="3" {...common} />
          <path d="M14 18h20l-2 22H16z" {...common} />
          <path d="M20 26h8" {...common} />
        </svg>
      );
  }
}
