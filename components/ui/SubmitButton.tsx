"use client";
import { useFormStatus } from "react-dom";
import type { ReactNode } from "react";
import { buttonClass } from "./Button";

type Props = {
  children: ReactNode;
  pendingLabel: string;
  variant?: "primary" | "accent" | "outline" | "danger";
  size?: "sm" | "md" | "lg";
  className?: string;
};

/** Disabled while its form is submitting, so actions are never sent twice. */
export function SubmitButton({ children, pendingLabel, variant = "primary", size = "md", className }: Props) {
  const { pending } = useFormStatus();
  return (
    <button type="submit" disabled={pending} aria-disabled={pending} className={buttonClass(variant, size, className)}>
      {pending ? pendingLabel : children}
    </button>
  );
}
