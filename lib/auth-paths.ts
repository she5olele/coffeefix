import type { Role } from "@/lib/auth";

/** Client-safe: where each role lands after signing in. */
export function homePathFor(role: Role): string {
  switch (role) {
    case "customer":
      return "/customer";
    case "technician":
    case "company_manager":
      return "/technician";
    default:
      return "/admin";
  }
}
