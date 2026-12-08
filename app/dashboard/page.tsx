import { redirect } from "next/navigation";
import { getCurrentUser, homePathFor } from "@/lib/auth";

/** Sends a signed-in user to the dashboard for their role. */
export default async function DashboardRedirect() {
  const user = await getCurrentUser();
  redirect(user ? homePathFor(user.role) : "/sign-in");
}
