import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.0";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function reply(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status, headers: { ...cors, "Content-Type": "application/json" },
  });
}

async function paystackRequest(key: string, path: string, method = "GET", body?: unknown) {
  const response = await fetch("https://api.paystack.co" + path, {
    method,
    headers: {
      Authorization: `Bearer ${key}`,
      Accept: "application/json",
      "Content-Type": "application/json",
    },
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok || data.status !== true) {
    const message = typeof data.message === "string" ? data.message : "Paystack request failed";
    throw new Error(message);
  }
  return data.data;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply({ error: "Method not allowed" }, 405);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) return reply({ error: "Authentication required" }, 401);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  let anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!anonKey) {
    try {
      const keys = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") ?? "{}");
      anonKey = keys.default ?? Object.values(keys)[0] as string | undefined;
    } catch { anonKey = undefined; }
  }
  const paystackKey = Deno.env.get("PAYSTACK_SECRET_KEY");
  if (!supabaseUrl || !anonKey || !paystackKey) {
    return reply({ error: "Server configuration incomplete", code: "CONFIG_MISSING" }, 503);
  }

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: userData, error: authError } = await userClient.auth.getUser();
  if (authError || !userData.user) return reply({ error: "Invalid or expired session" }, 401);
  if (userData.user.app_metadata?.lumina_role !== "owner") return reply({ error: "Owner access required" }, 403);

  let body: Record<string, unknown>;
  try { body = await req.json(); } catch { return reply({ error: "Invalid JSON body" }, 400); }
  const action = body.action;
  const mode = paystackKey.startsWith("sk_test_") ? "test" : "live";

  try {
    if (action === "verify_connection") {
      await paystackRequest(paystackKey, "/balance");
      return reply({ connected: true, provider: "paystack", mode,
        message: "Paystack API key verified. No transfers have been initiated." });
    }

    if (action === "list_banks") {
      const data = await paystackRequest(paystackKey, "/bank?country=nigeria&perPage=100");
      const banks = Array.isArray(data) ? data.map((b: Record<string, unknown>) => ({
        name: b.name, code: b.code, active: b.active !== false,
      })).filter((b: Record<string, unknown>) => b.name && b.code && b.active) : [];
      return reply({ banks, mode });
    }

    if (action === "resolve_account") {
      const accountNumber = String(body.account_number ?? "").replace(/\s/g, "");
      const bankCode = String(body.bank_code ?? "");
      if (!/^\d{10}$/.test(accountNumber) || !/^\d{2,8}$/.test(bankCode)) {
        return reply({ error: "Enter a valid 10-digit account number and select a bank." }, 400);
      }
      const qs = new URLSearchParams({ account_number: accountNumber, bank_code: bankCode });
      const data = await paystackRequest(paystackKey, "/bank/resolve?" + qs.toString());
      return reply({
        resolved: true,
        account_name: data.account_name,
        account_number: accountNumber,
        bank_code: bankCode,
        mode,
      });
    }

    if (action === "create_recipient") {
      const accountNumber = String(body.account_number ?? "").replace(/\s/g, "");
      const bankCode = String(body.bank_code ?? "");
      const requestedName = String(body.account_name ?? "").trim();
      const bankName = String(body.bank_name ?? "").trim();
      if (!/^\d{10}$/.test(accountNumber) || !/^\d{2,8}$/.test(bankCode) ||
          requestedName.length < 2 || bankName.length < 2) {
        return reply({ error: "Verified bank account details are required." }, 400);
      }
      const qs = new URLSearchParams({ account_number: accountNumber, bank_code: bankCode });
      const resolved = await paystackRequest(paystackKey, "/bank/resolve?" + qs.toString());
      const clean = (v: string) => v.toLowerCase().replace(/[^a-z0-9]/g, "");
      if (clean(String(resolved.account_name ?? "")) !== clean(requestedName)) {
        return reply({ error: "The account name changed during verification. Resolve it again before continuing." }, 409);
      }
      const recipient = await paystackRequest(paystackKey, "/transferrecipient", "POST", {
        type: "nuban",
        name: resolved.account_name,
        account_number: accountNumber,
        bank_code: bankCode,
        currency: "NGN",
        description: "LUMINA PIXEL owner withdrawal",
      });
      return reply({
        recipient_code: recipient.recipient_code,
        account_name: resolved.account_name,
        bank_name: recipient.details?.bank_name ?? bankName,
        masked_account_number: "******" + accountNumber.slice(-4),
        mode,
      });
    }

    if (action === "approve_withdrawal") {
      if (mode === "live" && Deno.env.get("PAYSTACK_LIVE_PAYOUTS_ENABLED") !== "true") {
        return reply({ error: "Live payouts are locked. Set PAYSTACK_LIVE_PAYOUTS_ENABLED=true only after the owner completes live-mode compliance and balance checks." }, 403);
      }
      const id = Number(body.withdrawal_id);
      if (!Number.isSafeInteger(id) || id <= 0) return reply({ error: "Invalid withdrawal request." }, 400);
      const { data: prepared, error: prepareError } = await userClient.rpc(
        "lumina_owner_prepare_withdrawal_transfer", { p_withdrawal_id: id },
      );
      if (prepareError) return reply({ error: prepareError.message }, 400);
      const reference = String(prepared.reference);
      // A stable reference is persisted before calling Paystack. Retrying this
      // action reuses it, protecting against duplicate transfers after timeouts.
      const transfer = await paystackRequest(paystackKey, "/transfer", "POST", {
        source: "balance",
        amount: Number(prepared.amount_ngn_kobo),
        currency: "NGN",
        recipient: String(prepared.recipient_code),
        reference,
        reason: "LUMINA PIXEL owner withdrawal",
      });
      const providerStatus = String(transfer.status ?? "pending").toLowerCase();
      const { data: recorded, error: recordError } = await userClient.rpc(
        "lumina_owner_record_withdrawal_transfer",
        {
          p_withdrawal_id: id,
          p_provider_status: ["success","pending","otp","processing","failed","reversed"].includes(providerStatus) ? providerStatus : "pending",
          p_transfer_code: transfer.transfer_code ?? null,
          p_provider_message: "Paystack transfer response: " + providerStatus,
        },
      );
      if (recordError) return reply({ error: "Transfer was submitted, but its status could not be saved. Verify using the same reference.", reference }, 502);
      return reply({
        submitted: true, status: recorded, provider_status: providerStatus,
        transfer_code: transfer.transfer_code ?? null, reference, mode,
        message: providerStatus === "otp"
          ? "Paystack requires transfer OTP approval. Enter the OTP to complete this transfer."
          : "Transfer submitted to Paystack. Check its status before treating it as paid.",
      });
    }

    if (action === "finalize_transfer") {
      if (mode === "live" && Deno.env.get("PAYSTACK_LIVE_PAYOUTS_ENABLED") !== "true") {
        return reply({ error: "Live payouts are locked until the owner explicitly enables them in Supabase." }, 403);
      }
      const id = Number(body.withdrawal_id);
      const otp = String(body.otp ?? "").trim();
      if (!Number.isSafeInteger(id) || id <= 0 || !/^\d{4,8}$/.test(otp)) {
        return reply({ error: "Enter the transfer OTP supplied by Paystack." }, 400);
      }
      const { data: rows, error: readError } = await userClient.from("lumina_owner_withdrawals")
        .select("transfer_code,provider_reference").eq("id", id).single();
      if (readError || !rows?.transfer_code) return reply({ error: "Transfer awaiting OTP was not found." }, 404);
      const finalized = await paystackRequest(paystackKey, "/transfer/finalize_transfer", "POST", {
        transfer_code: rows.transfer_code, otp,
      });
      const providerStatus = String(finalized.status ?? "pending").toLowerCase();
      const { data: recorded, error: recordError } = await userClient.rpc(
        "lumina_owner_record_withdrawal_transfer", {
          p_withdrawal_id: id,
          p_provider_status: ["success","pending","otp","processing","failed","reversed"].includes(providerStatus) ? providerStatus : "pending",
          p_transfer_code: finalized.transfer_code ?? rows.transfer_code,
          p_provider_message: "Paystack OTP finalization: " + providerStatus,
        });
      if (recordError) return reply({ error: recordError.message }, 502);
      return reply({ status: recorded, provider_status: providerStatus, message: "Transfer OTP submitted to Paystack." });
    }

    if (action === "verify_transfer") {
      const id = Number(body.withdrawal_id);
      if (!Number.isSafeInteger(id) || id <= 0) return reply({ error: "Invalid withdrawal request." }, 400);
      const { data: rows, error: readError } = await userClient.from("lumina_owner_withdrawals")
        .select("provider_reference").eq("id", id).single();
      if (readError || !rows?.provider_reference) return reply({ error: "No Paystack transfer reference exists for this request." }, 404);
      const data = await paystackRequest(paystackKey, "/transfer/verify/" + encodeURIComponent(rows.provider_reference));
      const providerStatus = String(data.status ?? "pending").toLowerCase();
      const { data: recorded, error: recordError } = await userClient.rpc(
        "lumina_owner_record_withdrawal_transfer", {
          p_withdrawal_id: id,
          p_provider_status: ["success","pending","otp","processing","failed","reversed"].includes(providerStatus) ? providerStatus : "pending",
          p_transfer_code: data.transfer_code ?? null,
          p_provider_message: "Paystack verification: " + providerStatus,
        });
      if (recordError) return reply({ error: recordError.message }, 502);
      return reply({ status: recorded, provider_status: providerStatus, reference: rows.provider_reference,
        message: "Paystack transfer status checked." });
    }

    return reply({ error: "Unsupported action" }, 400);
  } catch (error) {
    // Do not automatically release reserved funds on network errors: Paystack
    // may have accepted the transfer even if the response was interrupted.
    return reply({ error: error instanceof Error ? error.message : "Paystack request failed" }, 502);
  }
});
