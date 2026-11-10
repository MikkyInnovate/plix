// Auth helpers. The service-role key is read from the Edge Function
// environment and never leaves the server (PRD §6 Security; TF §8).
import { createClient, type SupabaseClient, type User } from "npm:@supabase/supabase-js@2";

const url = () => Deno.env.get("SUPABASE_URL") ?? "";
const anonKey = () => Deno.env.get("SUPABASE_ANON_KEY") ?? "";
const serviceKey = () => Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

/** Client that bypasses RLS. Only call svc_* functions and Storage with it. */
export function serviceClient(): SupabaseClient {
  return createClient(url(), serviceKey(), { auth: { persistSession: false } });
}

/** Client acting as the caller, so RLS applies (used for is_admin()). */
export function userClient(req: Request): SupabaseClient {
  return createClient(url(), anonKey(), {
    auth: { persistSession: false },
    global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
  });
}

/** The signed-in member, or null for a guest (anon key only). */
export async function getUser(req: Request): Promise<User | null> {
  const header = req.headers.get("Authorization") ?? "";
  if (!header.startsWith("Bearer ")) return null;
  const { data, error } = await userClient(req).auth.getUser(header.slice(7));
  if (error || !data.user || data.user.is_anonymous) return null;
  return data.user;
}

/** True when the caller holds an admin role (AC-SEC-02). Checked again inside svc_moderate. */
export async function isAdmin(req: Request): Promise<boolean> {
  const { data, error } = await userClient(req).rpc("is_admin");
  return !error && data === true;
}

/** For server-to-server functions (award_points, notify): the bearer must be the service key. */
export function isServiceCall(req: Request): boolean {
  const key = serviceKey();
  return key.length > 0 && req.headers.get("Authorization") === `Bearer ${key}`;
}
