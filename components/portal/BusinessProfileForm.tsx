"use client";
import { useActionState } from "react";
import { createBusinessProfile, type ActionState } from "@/app/(portal)/actions";
import { Field, Input, Select, describedBy } from "@/components/ui/Field";
import { SubmitButton } from "@/components/ui/SubmitButton";
import { Alert } from "@/components/ui/Card";
import { BUSINESS_TYPES } from "@/lib/validators/auth";
import type { Dictionary } from "@/lib/i18n/dictionaries/ar";

export function BusinessProfileForm({ a, e, loading }: { a: Dictionary["auth"]; e: Dictionary["errors"]; loading: string }) {
  const [state, action] = useActionState<ActionState, FormData>(createBusinessProfile, {});
  const err = (k?: string) => (k ? (e as Record<string, string>)[k] ?? e.generic : undefined);
  const f = state.fields ?? {};
  return (
    <form action={action} noValidate className="space-y-5">
      {state.error ? <Alert tone="danger">{err(state.error)}</Alert> : null}
      <Field id="businessName" label={a.businessName} error={err(f.businessName)}>
        <Input id="businessName" name="businessName" required aria-invalid={Boolean(f.businessName)} aria-describedby={describedBy("businessName", f.businessName)} />
      </Field>
      <Field id="businessType" label={a.businessType}>
        <Select id="businessType" name="businessType" defaultValue="specialty_cafe">
          {BUSINESS_TYPES.map((b) => <option key={b} value={b}>{a.businessTypes[b]}</option>)}
        </Select>
      </Field>
      <SubmitButton pendingLabel={loading} variant="accent">{a.createAccount}</SubmitButton>
    </form>
  );
}
