// notify · server-to-server only. Drains public.push_outbox and sends FCM.
// FR-NOT-02: the only six push types (push_kind enum). FR-NOT-03: switches
// are honoured when the row is queued (svc_enqueue_push). FR-NOT-04: at most
// one push per hour per person; anything more is batched into the next push
// (AC-NOT-04). Titles carry no emoji except tier 3 (FR-NOT-02).
// STUB: interface only. Copy must come from voice-and-tone §4.13; the lines
// below are the ARCH E-push examples, to be checked against the deck.
import { fail, notImplemented, preflight } from "../_shared/http.ts";
import { isServiceCall } from "../_shared/auth.ts";

export type PushKind = "send_received" | "send_request" | "status_change" | "helped" | "top10" | "icon_earned";

/** Example titles from ARCH §4 E-push. Data placeholders: {handle} {title} {icon}. */
export const TITLES: Record<PushKind, string> = {
  send_received: "@{handle} sent you a file",
  send_request: "@{handle} wants to send you a file",
  status_change: "Your {title} are live", // or "One fix needed on {title}" / removed copy (voice §4.13)
  helped: "Your {title} helped 5 students 🎉", // the only emoji allowed in a push title
  top10: "You're in this month's top 10",
  icon_earned: "You earned the {icon} icon",
};

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;
  if (!isServiceCall(req)) return fail("forbidden", 403);

  // TODO(step 2, feature F-push), run every minute by a schedule:
  // 1. select pending outbox rows grouped by profile_id
  // 2. skip a profile whose last sent push is < 1 h old (FR-NOT-04); its rows wait and go out as one batched push
  // 3. one row → its own title; several → one batched message (copy to be written in voice-and-tone §4.13)
  // 4. send via FCM HTTP v1 to every devices.fcm_token of the profile (service-account secret in Edge secrets)
  // 5. mark rows sent_at + batch_id; drop tokens FCM reports as unregistered
  return notImplemented("notify", {});
});
