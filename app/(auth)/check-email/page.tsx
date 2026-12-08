import Link from "next/link";
import { AuthCard } from "@/components/auth/AuthCard";
import { getI18n } from "@/lib/i18n";

export default async function CheckEmailPage() {
  const { t } = await getI18n();
  return (
    <AuthCard title={t.auth.checkEmailTitle}>
      <p className="leading-8 text-charcoal-700">{t.auth.checkEmailBody}</p>
      <Link href="/sign-in" className="mt-6 inline-block text-sm font-semibold text-copper-600 hover:underline">{t.auth.signIn}</Link>
    </AuthCard>
  );
}
