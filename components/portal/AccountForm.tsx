"use client";
import { useActionState } from "react";
import { updateAccount, type ActionState } from "@/app/(portal)/actions";
import { Field, Input, Select, describedBy } from "@/components/ui/Field";
import { SubmitButton } from "@/components/ui/SubmitButton";
import { Alert } from "@/components/ui/Card";
import type { Dictionary, Locale } from "@/lib/i18n";

export function AccountForm({ t, locale, defaults }: {
  t: Dictionary; locale: Locale; defaults: { fullName: string; phone: string };
}) {
  const [state, action] = useActionState<ActionState, FormData>(updateAccount, {});
  const e = t.errors;
  const err = (k?: string) => (k ? (e as Record<string, string>)[k] ?? e.generic : undefined);
  const f = state.fields ?? {};
  return (
    <form action={action} noValidate className="space-y-5">
      {state.ok ? <Alert tone="success">{t.common.saved}</Alert> : null}
      {state.error ? <Alert tone="danger">{err(state.error)}</Alert> : null}
      <Field id="fullName" label={t.auth.fullName} error={err(f.fullName)}>
        <Input id="fullName" name="fullName" defaultValue={defaults.fullName} required aria-invalid={Boolean(f.fullName)} aria-describedby={describedBy("fullName", f.fullName)} />
      </Field>
      <Field id="phone" label={t.auth.phone} hint={t.auth.phoneHint} error={err(f.phone)}>
        <Input id="phone" name="phone" type="tel" dir="ltr" defaultValue={defaults.phone} aria-invalid={Boolean(f.phone)} aria-describedby={describedBy("phone", f.phone, t.auth.phoneHint)} />
      </Field>
      <Field id="locale" label={t.portal.account.language}>
        <Select id="locale" name="locale" defaultValue={locale}>
          <option value="ar">{t.portal.account.arabic}</option>
          <option value="en">{t.portal.account.english}</option>
        </Select>
      </Field>
      <SubmitButton pendingLabel={t.common.saving}>{t.common.save}</SubmitButton>
    </form>
  );
}
