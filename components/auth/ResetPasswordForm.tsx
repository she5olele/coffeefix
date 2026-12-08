"use client";
import Link from "next/link";
import { useActionState } from "react";
import { resetPasswordAction, type FormState } from "@/app/(auth)/actions";
import { Field, Input, describedBy } from "@/components/ui/Field";
import { SubmitButton } from "@/components/ui/SubmitButton";
import { Alert } from "@/components/ui/Card";
import { PASSWORD_MIN } from "@/lib/validators/auth";
import type { Dictionary } from "@/lib/i18n/dictionaries/ar";

export function ResetPasswordForm({ a, e, loading, dashboard }: {
  a: Dictionary["auth"]; e: Dictionary["errors"]; loading: string; dashboard: string;
}) {
  const [state, action] = useActionState<FormState, FormData>(resetPasswordAction, {});
  const err = (k?: string) => (k ? (e as Record<string, string>)[k] ?? e.generic : undefined);
  if (state.ok) {
    return (
      <div className="space-y-5">
        <Alert tone="success">{a.passwordUpdated}</Alert>
        <Link href="/dashboard" className="text-sm font-semibold text-copper-600 hover:underline">{dashboard}</Link>
      </div>
    );
  }
  const f = state.fields ?? {};
  return (
    <form action={action} noValidate className="space-y-5">
      {state.error ? <Alert tone="danger">{err(state.error)}</Alert> : null}
      <Field id="password" label={a.newPassword} hint={a.passwordHint} error={err(f.password)}>
        <Input id="password" name="password" type="password" autoComplete="new-password" dir="ltr" minLength={PASSWORD_MIN} required
          aria-invalid={Boolean(f.password)} aria-describedby={describedBy("password", f.password, a.passwordHint)} />
      </Field>
      <Field id="confirmPassword" label={a.confirmPassword} error={err(f.confirmPassword)}>
        <Input id="confirmPassword" name="confirmPassword" type="password" autoComplete="new-password" dir="ltr" required
          aria-invalid={Boolean(f.confirmPassword)} aria-describedby={describedBy("confirmPassword", f.confirmPassword)} />
      </Field>
      <SubmitButton pendingLabel={loading} className="w-full" size="lg">{a.savePassword}</SubmitButton>
    </form>
  );
}
