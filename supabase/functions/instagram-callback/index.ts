import { createClient } from "npm:@supabase/supabase-js@2";

function formatError(err: unknown): string {
  if (err instanceof Error) return err.message;
  if (typeof err === "object" && err !== null) {
    const obj = err as Record<string, unknown>;
    const parts = [obj.message, obj.details, obj.hint, obj.code]
      .filter((v) => typeof v === "string" && v.length > 0)
      .map(String);
    if (parts.length > 0) return parts.join(" | ");
    try {
      return JSON.stringify(err);
    } catch {
      return "Unknown error";
    }
  }
  return String(err);
}

function textResponse(body: string, status = 200): Response {
  return new Response(body, {
    status,
    headers: { "Content-Type": "text/plain; charset=utf-8" },
  });
}

async function resolveInstagramAccountId(
  accessToken: string,
  metaAppId: string,
  metaAppSecret: string,
): Promise<{ igId: string | null; debugInfo: string }> {
  // 1. Check assigned_instagram_accounts (Business Portfolio assets)
  const assignedUrl = new URL(
    "https://graph.facebook.com/v27.0/me/assigned_instagram_accounts",
  );
  assignedUrl.searchParams.set("fields", "id,username");
  assignedUrl.searchParams.set("access_token", accessToken);
  const assignedRes = await fetch(assignedUrl.toString());
  const assignedJson = await assignedRes.json();
  if (
    assignedRes.ok &&
    Array.isArray(assignedJson.data) &&
    assignedJson.data[0]?.id
  ) {
    return { igId: String(assignedJson.data[0].id), debugInfo: "assigned" };
  }

  // 2. Check Facebook Pages linked to an Instagram Business Account
  const pagesUrl = new URL("https://graph.facebook.com/v27.0/me/accounts");
  pagesUrl.searchParams.set(
    "fields",
    "id,name,instagram_business_account{id,username}",
  );
  pagesUrl.searchParams.set("access_token", accessToken);
  const pagesRes = await fetch(pagesUrl.toString());
  const pagesJson = await pagesRes.json();
  if (pagesRes.ok && Array.isArray(pagesJson.data)) {
    for (const page of pagesJson.data) {
      if (page?.instagram_business_account?.id) {
        return {
          igId: String(page.instagram_business_account.id),
          debugInfo: "page_linked",
        };
      }
    }
  }

  // 3. Extract target_ids directly from Meta Business Login granular_scopes
  const debugUrl = new URL("https://graph.facebook.com/v27.0/debug_token");
  debugUrl.searchParams.set("input_token", accessToken);
  debugUrl.searchParams.set("access_token", `${metaAppId}|${metaAppSecret}`);
  const debugRes = await fetch(debugUrl.toString());
  const debugJson = await debugRes.json();
  const scopes = debugJson?.data?.granular_scopes;
  if (Array.isArray(scopes)) {
    for (const s of scopes) {
      if (
        typeof s?.scope === "string" &&
        s.scope.startsWith("instagram_") &&
        Array.isArray(s.target_ids) &&
        s.target_ids[0]
      ) {
        return { igId: String(s.target_ids[0]), debugInfo: "granular_scopes" };
      }
    }
  }

  return {
    igId: null,
    debugInfo: JSON.stringify({
      assigned: assignedJson?.error?.message ?? assignedJson?.data ?? null,
      pages: pagesJson?.error?.message ?? pagesJson?.data ?? null,
    }),
  };
}

Deno.serve(async (req: Request) => {
  const url = new URL(req.url);
  const code = url.searchParams.get("code");
  const state = url.searchParams.get("state") ?? "";
  const error = url.searchParams.get("error");
  const errorDescription = url.searchParams.get("error_description");

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const adminClient = createClient(supabaseUrl, supabaseServiceKey);

  const recordStateError = async (msg: string) => {
    if (!state) return;
    try {
      await adminClient
        .from("oauth_states")
        .update({ state: `ERR:${msg}` })
        .eq("state", state);
    } catch {
      // Ignore if state row was already removed
    }
  };

  if (!code) {
    const msg = errorDescription ?? error ?? "Instagram login was cancelled.";
    await recordStateError(msg);
    return textResponse(
      `INSTA IQ — LOGIN CANCELLED\n\n${msg}\n\nSwitch back to the INSTA IQ app to try again.`,
      400,
    );
  }

  try {
    const metaAppId = Deno.env.get("META_APP_ID")!;
    const metaAppSecret = Deno.env.get("META_APP_SECRET")!;
    const redirectUri = `${supabaseUrl}/functions/v1/instagram-callback`;

    let userId = "";
    if (state) {
      const { data: stateRow } = await adminClient
        .from("oauth_states")
        .select("user_id")
        .eq("state", state)
        .maybeSingle();

      if (stateRow?.user_id) {
        userId = String(stateRow.user_id);
      } else if (state.includes(".")) {
        userId = state.split(".")[0];
      }
    }

    if (!userId) {
      return textResponse(
        "INSTA IQ — SESSION MISSING\n\nCould not match this login to your app session. Switch back to INSTA IQ and tap Connect again.",
        400,
      );
    }

    const cleanCode = code.replace(/#_$/, "");
    const tokenUrl = new URL("https://graph.facebook.com/v27.0/oauth/access_token");
    tokenUrl.searchParams.set("client_id", metaAppId);
    tokenUrl.searchParams.set("client_secret", metaAppSecret);
    tokenUrl.searchParams.set("redirect_uri", redirectUri);
    tokenUrl.searchParams.set("code", cleanCode);

    const tokenRes = await fetch(tokenUrl.toString());
    const tokenJson = await tokenRes.json();

    if (!tokenRes.ok || !tokenJson.access_token) {
      const msg = String(tokenJson?.error?.message ?? "Token exchange failed");
      await recordStateError(msg);
      return textResponse(
        `INSTA IQ — META TOKEN ERROR\n\n${msg}\n\nSwitch back to INSTA IQ.`,
        400,
      );
    }

    const accessToken: string = tokenJson.access_token;
    const expiresInSeconds = Number(tokenJson.expires_in ?? 0);
    const expiresAt = expiresInSeconds > 0
      ? new Date(Date.now() + expiresInSeconds * 1000).toISOString()
      : new Date(Date.now() + 3650 * 24 * 60 * 60 * 1000).toISOString();

    const { igId, debugInfo } = await resolveInstagramAccountId(
      accessToken,
      metaAppId,
      metaAppSecret,
    );

    if (!igId) {
      const msg = `No Instagram Business/Creator account returned by Meta (${debugInfo}).`;
      await recordStateError(msg);
      return textResponse(
        `INSTA IQ — ACCOUNT NOT FOUND\n\n${msg}\n\nSwitch back to INSTA IQ.`,
        400,
      );
    }

    const profileUrl = new URL(`https://graph.facebook.com/v27.0/${igId}`);
    profileUrl.searchParams.set(
      "fields",
      "id,username,name,profile_picture_url,followers_count,follows_count,media_count",
    );
    profileUrl.searchParams.set("access_token", accessToken);

    const profileRes = await fetch(profileUrl.toString());
    const profile = await profileRes.json();

    if (!profileRes.ok || !profile?.id) {
      const msg = String(
        profile?.error?.message ?? "Could not load Instagram profile from Meta.",
      );
      await recordStateError(msg);
      return textResponse(
        `INSTA IQ — PROFILE ERROR\n\n${msg}\n\nSwitch back to INSTA IQ.`,
        400,
      );
    }

    const igUserId = String(profile.id);
    const username = String(profile.username ?? "");
    const nowIso = new Date().toISOString();

    const accountFields = {
      user_id: userId,
      ig_user_id: igUserId,
      username,
      name: profile.name ?? null,
      account_type: "PROFESSIONAL",
      profile_picture_url: profile.profile_picture_url ?? null,
      followers_count: profile.followers_count ?? 0,
      follows_count: profile.follows_count ?? 0,
      media_count: profile.media_count ?? 0,
      updated_at: nowIso,
    };

    const { data: existingByIg, error: lookupIgErr } = await adminClient
      .from("instagram_accounts")
      .select("ig_user_id")
      .eq("ig_user_id", igUserId)
      .maybeSingle();

    if (lookupIgErr) throw lookupIgErr;

    if (existingByIg) {
      await adminClient
        .from("instagram_accounts")
        .delete()
        .eq("user_id", userId)
        .neq("ig_user_id", igUserId);

      const { error: updateAccErr } = await adminClient
        .from("instagram_accounts")
        .update(accountFields)
        .eq("ig_user_id", igUserId);
      if (updateAccErr) throw updateAccErr;
    } else {
      const { data: existingByUser } = await adminClient
        .from("instagram_accounts")
        .select("user_id")
        .eq("user_id", userId)
        .maybeSingle();

      if (existingByUser) {
        const { error: updateAccErr } = await adminClient
          .from("instagram_accounts")
          .update(accountFields)
          .eq("user_id", userId);
        if (updateAccErr) throw updateAccErr;
      } else {
        const { error: insertAccErr } = await adminClient
          .from("instagram_accounts")
          .insert(accountFields);
        if (insertAccErr) throw insertAccErr;
      }
    }

    const tokenFields = {
      ig_user_id: igUserId,
      user_id: userId,
      access_token: accessToken,
      token_type: tokenJson.token_type ?? "bearer",
      expires_at: expiresAt,
      updated_at: nowIso,
    };

    const { data: existingToken, error: lookupTokErr } = await adminClient
      .from("instagram_tokens")
      .select("ig_user_id")
      .eq("ig_user_id", igUserId)
      .maybeSingle();

    if (lookupTokErr) throw lookupTokErr;

    if (existingToken) {
      const { error: updateTokErr } = await adminClient
        .from("instagram_tokens")
        .update(tokenFields)
        .eq("ig_user_id", igUserId);
      if (updateTokErr) throw updateTokErr;
    } else {
      const { error: insertTokErr } = await adminClient
        .from("instagram_tokens")
        .insert(tokenFields);
      if (insertTokErr) throw insertTokErr;
    }

    if (state) {
      await adminClient.from("oauth_states").delete().eq("state", state);
    }

    return textResponse(
      `INSTA IQ — CONNECTED @${username}\n\nYour Instagram account is now linked!\nSwitch back to the INSTA IQ app to view your live insights.`,
      200,
    );
  } catch (err) {
    const msg = formatError(err);
    await recordStateError(msg);
    return textResponse(
      `INSTA IQ — CONNECTION ERROR\n\n${msg}\n\nSwitch back to INSTA IQ.`,
      500,
    );
  }
});