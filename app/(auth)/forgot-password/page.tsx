import { AuthCard } from "@/components/auth/AuthCard";
import { ForgotPasswordForm } from "@/components/auth/ForgotPasswordForm";
import { getI18n } from "@/lib/i18n";

export default async function ForgotPasswordPage() {
  const { t } = await getI18n();
  return (
    <AuthCard title={t.auth.forgotTitle} subtitle={t.auth.forgotBody}>
      <ForgotPasswordForm a={t.auth} e={t.errors} loading={t.common.loading} />
    </AuthCard>
  );
}
