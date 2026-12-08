import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { AuthCard } from "@/components/auth/AuthCard";
import { SignInForm } from "@/components/auth/SignInForm";
import { getI18n } from "@/lib/i18n";
import { getCurrentUser, homePathFor } from "@/lib/auth";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.auth.signInTitle };
}

type SP = Promise<{ next?: string; error?: string }>;

export default async function SignInPage({ searchParams }: { searchParams: SP }) {
  const [{ t }, user, sp] = await Promise.all([getI18n(), getCurrentUser(), searchParams]);
  if (user) redirect(homePathFor(user.role));
  const next = sp.next?.startsWith("/") && !sp.next.startsWith("//") ? sp.next : undefined;
  const initialError = sp.error === "link_invalid" ? "link_invalid" : undefined;
  return (
    <AuthCard title={t.auth.signInTitle} subtitle={t.auth.signInSubtitle}>
      <SignInForm a={t.auth} e={t.errors} loading={t.common.loading} next={next} initialError={initialError} />
    </AuthCard>
  );
}
