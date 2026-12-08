import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { AuthCard } from "@/components/auth/AuthCard";
import { SignUpForm } from "@/components/auth/SignUpForm";
import { getI18n } from "@/lib/i18n";
import { getCurrentUser, homePathFor } from "@/lib/auth";
import { ACCOUNT_TYPES } from "@/lib/validators/auth";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.auth.signUpTitle };
}

type SP = Promise<{ type?: string }>;

export default async function SignUpPage({ searchParams }: { searchParams: SP }) {
  const [{ t }, user, sp] = await Promise.all([getI18n(), getCurrentUser(), searchParams]);
  if (user) redirect(homePathFor(user.role));
  const initialType = (ACCOUNT_TYPES as readonly string[]).includes(sp.type ?? "")
    ? (sp.type as (typeof ACCOUNT_TYPES)[number])
    : "customer";
  return (
    <AuthCard title={t.auth.signUpTitle} subtitle={t.auth.signUpSubtitle}>
      <SignUpForm a={t.auth} e={t.errors} loading={t.common.loading} initialType={initialType} />
    </AuthCard>
  );
}
