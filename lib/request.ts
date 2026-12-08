import "server-only";
import { headers } from "next/headers";

/** Current path, set by the middleware. */
export async function currentPath(): Promise<string> {
  return (await headers()).get("x-pathname") ?? "/";
}
