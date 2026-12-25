import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function reply(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply({ error: "Method not allowed" }, 405);
  const authHeader = req.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) return reply({ error: "Authentication required" }, 401);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const paystackKey = Deno.env.get("PAYSTACK_SECRET_KEY");
  if (!supabaseUrl || !anonKey || !Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || !paystackKey) {
    return reply({ error: "Server configuration incomplete", code: "CONFIG_MISSING" }, 503);
  }

  const { createClient } = await import("https://esm.sh/@supabase/supabase-js@2.57.0");
  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data, error } = await userClient.auth.getUser();
  if (error || !data.user) return reply({ error: "Invalid or expired session" }, 401);
  if (data.user.app_metadata?.lumina_role !== "owner") return reply({ error: "Owner access required" }, 403);

  let body: { action?: string };
  try { body = await req.json(); } catch { return reply({ error: "Invalid JSON body" }, 400); }
  if (body.action !== "verify_connection") return reply({ error: "Unsupported action" }, 400);

  try {
    const response = await fetch("https://api.paystack.co/balance", {
      headers: { Authorization: `Bearer ${paystackKey}`, Accept: "application/json" },
    });
    const result = await response.json();
    if (!response.ok || result.status !== true) {
      return reply({ connected: false, provider: "paystack",
        mode: paystackKey.startsWith("sk_test_") ? "test" : "live",
        error: "Paystack did not accept the configured key" }, 502);
    }
    return reply({ connected: true, provider: "paystack",
      mode: paystackKey.startsWith("sk_test_") ? "test" : "live",
      message: "Paystack API key verified. No transfers have been initiated." });
  } catch {
    return reply({ connected: false, error: "Could not reach Paystack" }, 502);
  }
});