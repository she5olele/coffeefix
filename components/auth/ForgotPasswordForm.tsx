"use client";
import Link from "next/link";
import { useActionState } from "react";
import { forgotPasswordAction, type FormState } from "@/app/(auth)/actions";
import { Field, Input, describedBy } from "@/components/ui/Field";
import { SubmitButton } from "@/components/ui/SubmitButton";
import { Alert } from "@/components/ui/Card";
import type { Dictionary } from "@/lib/i18n/dictionaries/ar";

export function ForgotPasswordForm({ a, e, loading }: { a: Dictionary["auth"]; e: Dictionary["errors"]; loading: string }) {
  const [state, action] = useActionState<FormState, FormData>(forgotPasswordAction, {});
  const err = (k?: string) => (k ? (e as Record<string, string>)[k] ?? e.generic : undefined);
  if (state.ok) return <Alert tone="success">{a.linkSent}</Alert>;
  const f = state.fields ?? {};
  return (
    <form action={action} noValidate className="space-y-5">
      {state.error ? <Alert tone="danger">{err(state.error)}</Alert> : null}
      <Field id="email" label={a.email} error={err(f.email)}>
        <Input id="email" name="email" type="email" autoComplete="email" dir="ltr" required defaultValue={state.values?.email}
          aria-invalid={Boolean(f.email)} aria-describedby={describedBy("email", f.email)} />
      </Field>
      <SubmitButton pendingLabel={loading} className="w-full" size="lg">{a.sendLink}</SubmitButton>
      <Link href="/sign-in" className="block text-center text-sm font-semibold text-copper-600 hover:underline">{a.signIn}</Link>
    </form>
  );
}
