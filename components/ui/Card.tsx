import type { ComponentProps } from "react";
import { cn } from "./cn";

export function Card({ className, ...rest }: ComponentProps<"div">) {
  return <div className={cn("rounded-2xl border border-cream-200 bg-white p-6 shadow-card", className)} {...rest} />;
}

type Tone = "neutral" | "success" | "warning" | "danger" | "copper";
const tones: Record<Tone, string> = {
  neutral: "bg-cream-100 text-espresso-700",
  success: "bg-success-50 text-success-600",
  warning: "bg-warning-50 text-warning-600",
  danger: "bg-danger-50 text-danger-600",
  copper: "bg-copper-100 text-copper-700",
};

export function Badge({ tone = "neutral", className, ...rest }: ComponentProps<"span"> & { tone?: Tone }) {
  return (
    <span
      className={cn("inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-xs font-semibold", tones[tone], className)}
      {...rest}
    />
  );
}

export function Alert({ tone = "neutral", className, ...rest }: ComponentProps<"div"> & { tone?: Tone }) {
  return <div role="status" className={cn("rounded-xl px-4 py-3 text-sm", tones[tone], className)} {...rest} />;
}
