import Link from "next/link";
import { AuthCard } from "@/components/auth/AuthCard";
import { ResetPasswordForm } from "@/components/auth/ResetPasswordForm";
import { Alert } from "@/components/ui/Card";
import { getI18n } from "@/lib/i18n";
import { createClient } from "@/lib/supabase/server";

/** Reached from the recovery e-mail via /auth/confirm, which has already started a session. */
export default async function ResetPasswordPage() {
  const { t } = await getI18n();
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  return (
    <AuthCard title={t.auth.resetTitle}>
      {user ? (
        <ResetPasswordForm a={t.auth} e={t.errors} loading={t.common.loading} dashboard={t.nav.dashboard} />
      ) : (
        <div className="space-y-4">
          <Alert tone="danger">{t.auth.linkInvalid}</Alert>
          <Link href="/forgot-password" className="text-sm font-semibold text-copper-600 hover:underline">{t.auth.forgotTitle}</Link>
        </div>
      )}
    </AuthCard>
  );
}
