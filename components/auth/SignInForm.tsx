"use client";
import Link from "next/link";
import { useActionState } from "react";
import { signInAction, type FormState } from "@/app/(auth)/actions";
import { Field, Input, describedBy } from "@/components/ui/Field";
import { SubmitButton } from "@/components/ui/SubmitButton";
import { Alert } from "@/components/ui/Card";
import type { Dictionary } from "@/lib/i18n/dictionaries/ar";

type Props = { a: Dictionary["auth"]; e: Dictionary["errors"]; loading: string; next?: string; initialError?: string };

export function SignInForm({ a, e, loading, next, initialError }: Props) {
  const [state, action] = useActionState<FormState, FormData>(signInAction, { error: initialError });
  const err = (k?: string) => (k ? (e as Record<string, string>)[k] ?? e.generic : undefined);
  const f = state.fields ?? {};
  return (
    <form action={action} noValidate className="space-y-5">
      {state.error ? <Alert tone="danger">{err(state.error)}</Alert> : null}
      {next ? <input type="hidden" name="next" value={next} /> : null}
      <Field id="email" label={a.email} error={err(f.email)}>
        <Input id="email" name="email" type="email" autoComplete="email" dir="ltr" required
          defaultValue={state.values?.email} aria-invalid={Boolean(f.email)} aria-describedby={describedBy("email", f.email)} />
      </Field>
      <Field id="password" label={a.password} error={err(f.password)}>
        <Input id="password" name="password" type="password" autoComplete="current-password" dir="ltr" required
          aria-invalid={Boolean(f.password)} aria-describedby={describedBy("password", f.password)} />
      </Field>
      <div className="flex justify-end">
        <Link href="/forgot-password" className="text-sm font-medium text-copper-600 hover:underline">{a.forgot}</Link>
      </div>
      <SubmitButton pendingLabel={loading} className="w-full" size="lg">{a.signIn}</SubmitButton>
      <p className="text-center text-sm text-charcoal-500">
        {a.noAccount} <Link href="/sign-up" className="font-semibold text-copper-600 hover:underline">{a.createAccount}</Link>
      </p>
    </form>
  );
}
