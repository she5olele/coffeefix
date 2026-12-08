"use client";
import Link from "next/link";
import { useActionState, useState } from "react";
import { signUpAction, type FormState } from "@/app/(auth)/actions";
import { Field, Input, Select, describedBy } from "@/components/ui/Field";
import { SubmitButton } from "@/components/ui/SubmitButton";
import { Alert } from "@/components/ui/Card";
import { cn } from "@/components/ui/cn";
import { ACCOUNT_TYPES, BUSINESS_TYPES, PASSWORD_MIN } from "@/lib/validators/auth";
import type { Dictionary } from "@/lib/i18n/dictionaries/ar";

type AccountType = (typeof ACCOUNT_TYPES)[number];
type Props = { a: Dictionary["auth"]; e: Dictionary["errors"]; loading: string; initialType: AccountType };

export function SignUpForm({ a, e, loading, initialType }: Props) {
  const [state, action] = useActionState<FormState, FormData>(signUpAction, {});
  const [type, setType] = useState<AccountType>((state.values?.accountType as AccountType) || initialType);
  const err = (k?: string) => (k ? (e as Record<string, string>)[k] ?? e.generic : undefined);
  const f = state.fields ?? {};
  const v = state.values ?? {};
  const input = (name: string) => ({
    id: name, name, defaultValue: v[name], "aria-invalid": Boolean(f[name]), "aria-describedby": describedBy(name, f[name]),
  });

  return (
    <form action={action} noValidate className="space-y-5">
      {state.error ? <Alert tone="danger">{err(state.error)}</Alert> : null}

      <fieldset>
        <legend className="mb-2 text-sm font-medium text-charcoal-700">{a.accountType}</legend>
        <div className="grid gap-2 sm:grid-cols-3">
          {ACCOUNT_TYPES.map((k) => (
            <label key={k} className={cn(
              "cursor-pointer rounded-xl border p-3 text-sm transition has-[:focus-visible]:ring-2 has-[:focus-visible]:ring-copper-500",
              type === k ? "border-copper-500 bg-copper-100/60" : "border-cream-200 hover:border-cream-300",
            )}>
              <input type="radio" name="accountType" value={k} checked={type === k} onChange={() => setType(k)} className="sr-only" />
              <span className="block font-semibold text-espresso-900">{a.accountTypes[k].title}</span>
              <span className="mt-1 block text-xs leading-5 text-charcoal-500">{a.accountTypes[k].body}</span>
            </label>
          ))}
        </div>
      </fieldset>

      <Field id="fullName" label={a.fullName} error={err(f.fullName)}>
        <Input {...input("fullName")} autoComplete="name" required />
      </Field>

      {type === "customer" ? (
        <div className="grid gap-4 sm:grid-cols-2">
          <Field id="businessName" label={a.businessName} error={err(f.businessName)}>
            <Input {...input("businessName")} autoComplete="organization" required />
          </Field>
          <Field id="businessType" label={a.businessType}>
            <Select id="businessType" name="businessType" defaultValue={v.businessType || "specialty_cafe"}>
              {BUSINESS_TYPES.map((b) => <option key={b} value={b}>{a.businessTypes[b]}</option>)}
            </Select>
          </Field>
        </div>
      ) : null}

      {type === "company_manager" ? (
        <Field id="companyName" label={a.companyName} error={err(f.companyName)}>
          <Input {...input("companyName")} autoComplete="organization" required />
        </Field>
      ) : null}

      <div className="grid gap-4 sm:grid-cols-2">
        <Field id="phone" label={a.phone} hint={a.phoneHint} error={err(f.phone)}>
          <Input {...input("phone")} type="tel" inputMode="tel" autoComplete="tel" dir="ltr" required />
        </Field>
        <Field id="email" label={a.email} error={err(f.email)}>
          <Input {...input("email")} type="email" autoComplete="email" dir="ltr" required />
        </Field>
      </div>

      <div className="grid gap-4 sm:grid-cols-2">
        <Field id="password" label={a.password} hint={a.passwordHint} error={err(f.password)}>
          <Input id="password" name="password" type="password" autoComplete="new-password" dir="ltr" minLength={PASSWORD_MIN} required
            aria-invalid={Boolean(f.password)} aria-describedby={describedBy("password", f.password, a.passwordHint)} />
        </Field>
        <Field id="confirmPassword" label={a.confirmPassword} error={err(f.confirmPassword)}>
          <Input id="confirmPassword" name="confirmPassword" type="password" autoComplete="new-password" dir="ltr" required
            aria-invalid={Boolean(f.confirmPassword)} aria-describedby={describedBy("confirmPassword", f.confirmPassword)} />
        </Field>
      </div>

      <div>
        <label className="flex items-start gap-3 text-sm text-charcoal-700">
          <input type="checkbox" name="agree" className="mt-1 h-4 w-4 accent-copper-500" aria-invalid={Boolean(f.agree)} />
          <span>
            <Link href="/terms" target="_blank" className="underline decoration-copper-300 underline-offset-4">{a.agree}</Link>
          </span>
        </label>
        {f.agree ? <p role="alert" className="mt-1 text-xs font-medium text-danger-600">{err(f.agree)}</p> : null}
      </div>

      <SubmitButton pendingLabel={loading} variant="accent" size="lg" className="w-full">{a.createAccount}</SubmitButton>
      <p className="text-center text-sm text-charcoal-500">
        {a.haveAccount} <Link href="/sign-in" className="font-semibold text-copper-600 hover:underline">{a.signIn}</Link>
      </p>
    </form>
  );
}
