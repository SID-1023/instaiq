import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Missing login session" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const metaAppId = Deno.env.get("META_APP_ID")!;
    const metaAppSecret = Deno.env.get("META_APP_SECRET")!;
    const redirectUri = `${supabaseUrl}/functions/v1/instagram-callback`;

    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const {
      data: { user },
      error: userError,
    } = await userClient.auth.getUser();

    if (userError || !user) {
      return new Response(JSON.stringify({ error: "Invalid app session" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { code } = await req.json();
    if (!code || typeof code !== "string") {
      return new Response(JSON.stringify({ error: "Missing login code" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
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
      return new Response(
        JSON.stringify({ error: "Token exchange failed", details: tokenJson }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const accessToken: string = tokenJson.access_token;
    const expiresInSeconds = Number(tokenJson.expires_in ?? 0);
    const expiresAt = expiresInSeconds > 0
      ? new Date(Date.now() + expiresInSeconds * 1000).toISOString()
      : new Date(Date.now() + 3650 * 24 * 60 * 60 * 1000).toISOString();

    const assignedUrl = new URL("https://graph.facebook.com/v27.0/me/assigned_instagram_accounts");
    assignedUrl.searchParams.set("fields", "id,username");
    assignedUrl.searchParams.set("access_token", accessToken);

    const assignedRes = await fetch(assignedUrl.toString());
    const assignedJson = await assignedRes.json();
    const firstAccount = Array.isArray(assignedJson.data) ? assignedJson.data[0] : null;

    if (!assignedRes.ok || !firstAccount?.id) {
      return new Response(
        JSON.stringify({
          error: "No Instagram Creator/Business account was shared during login.",
          details: assignedJson,
        }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const profileUrl = new URL(`https://graph.facebook.com/v27.0/${firstAccount.id}`);
    profileUrl.searchParams.set(
      "fields",
      "id,username,name,profile_picture_url,followers_count,follows_count,media_count",
    );
    profileUrl.searchParams.set("access_token", accessToken);

    const profileRes = await fetch(profileUrl.toString());
    const profile = await profileRes.json();

    if (!profileRes.ok || !profile?.id) {
      return new Response(
        JSON.stringify({ error: "Could not load Instagram profile", details: profile }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const adminClient = createClient(supabaseUrl, supabaseServiceKey);

    const accountPayload = {
      user_id: user.id,
      ig_user_id: String(profile.id),
      username: profile.username ?? firstAccount.username,
      name: profile.name ?? null,
      account_type: "PROFESSIONAL",
      profile_picture_url: profile.profile_picture_url ?? null,
      followers_count: profile.followers_count ?? 0,
      follows_count: profile.follows_count ?? 0,
      media_count: profile.media_count ?? 0,
      updated_at: new Date().toISOString(),
    };

    const { error: accountErr } = await adminClient
      .from("instagram_accounts")
      .upsert(accountPayload, { onConflict: "user_id" });

    if (accountErr) throw accountErr;

    const { error: tokenErr } = await adminClient.from("instagram_tokens").upsert({
      ig_user_id: String(profile.id),
      user_id: user.id,
      access_token: accessToken,
      token_type: tokenJson.token_type ?? "bearer",
      expires_at: expiresAt,
      updated_at: new Date().toISOString(),
    });

    if (tokenErr) throw tokenErr;

    return new Response(JSON.stringify({ account: accountPayload }), {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});