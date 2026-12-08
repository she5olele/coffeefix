import { NextResponse } from "next/server";

export const dynamic = "force-dynamic";

/** Liveness probe. Returns ok without touching the database so it stays cheap. */
export function GET() {
  return NextResponse.json({ status: "ok", service: "coffeefix", time: new Date().toISOString() });
}
