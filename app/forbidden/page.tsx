import Link from "next/link";
import { getI18n } from "@/lib/i18n";
import { getCurrentUser, homePathFor } from "@/lib/auth";
import { LinkButton } from "@/components/ui/Button";

type SP = Promise<{ reason?: string }>;

export default async function ForbiddenPage({ searchParams }: { searchParams: SP }) {
  const [{ t }, user, sp] = await Promise.all([getI18n(), getCurrentUser(), searchParams]);
  const fb = t.portal.forbidden;
  const suspended = sp.reason === "suspended";
  return (
    <main id="main" className="flex min-h-dvh flex-col items-center justify-center bg-cream-100 px-4 text-center">
      <div className="max-w-md">
        <p className="text-5xl">🔒</p>
        <h1 className="mt-4 text-2xl font-bold text-espresso-900">{fb.title}</h1>
        <p className="mt-2 text-charcoal-700">{suspended ? fb.suspended : fb.body}</p>
        <div className="mt-6 flex justify-center gap-3">
          {user && !suspended ? <LinkButton href={homePathFor(user.role)} variant="primary">{fb.goHome}</LinkButton> : null}
          <LinkButton href="/" variant="outline">{t.nav.home}</LinkButton>
        </div>
      </div>
    </main>
  );
}
