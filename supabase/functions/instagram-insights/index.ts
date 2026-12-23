import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface InsightMetric {
  name: string;
  values?: Array<{ value: number | Record<string, number>; end_time?: string }>;
  total_value?: { value: number };
}

function extractMetricValue(
  metrics: InsightMetric[] | undefined,
  name: string,
): number {
  if (!Array.isArray(metrics)) return 0;
  const item = metrics.find((m) => m.name === name);
  if (!item) return 0;
  if (typeof item.total_value?.value === "number") {
    return item.total_value.value;
  }
  if (Array.isArray(item.values) && item.values.length > 0) {
    return item.values.reduce(
      (sum, v) => sum + (typeof v.value === "number" ? v.value : 0),
      0,
    );
  }
  return 0;
}

async function queryInsightsNode(
  nodeId: string,
  metricList: string,
  accessToken: string,
): Promise<{ data: InsightMetric[]; error?: string }> {
  const url = new URL(`https://graph.facebook.com/v27.0/${nodeId}/insights`);
  url.searchParams.set("metric", metricList);
  url.searchParams.set("access_token", accessToken);
  const res = await fetch(url.toString());
  const json = await res.json();
  if (res.ok && Array.isArray(json.data)) {
    return { data: json.data as InsightMetric[] };
  }
  const errMsg =
    json?.error?.message ?? `Insights request failed (${res.status})`;
  return { data: [], error: errMsg };
}

async function fetchMediaInsights(
  mediaId: string,
  isReel: boolean,
  accessToken: string,
): Promise<{ metrics: Record<string, number>; warning?: string }> {
  const fullList = isReel
    ? "views,reach,likes,comments,saved,shares,total_interactions,ig_reels_avg_watch_time,ig_reels_video_view_total_time"
    : "views,reach,likes,comments,saved,shares,total_interactions";

  const primary = await queryInsightsNode(mediaId, fullList, accessToken);
  let data = primary.data;
  let warning: string | undefined;

  // If Meta rejects any single metric in the batch, query core metrics individually
  if (data.length === 0) {
    const coreMetrics = [
      "views",
      "reach",
      "likes",
      "comments",
      "saved",
      "shares",
      "total_interactions",
    ];
    if (isReel) coreMetrics.push("ig_reels_avg_watch_time");

    const results = await Promise.all(
      coreMetrics.map((m) => queryInsightsNode(mediaId, m, accessToken)),
    );
    data = results.flatMap((r) => r.data);
    if (data.length === 0) {
      warning = primary.error ?? results.find((r) => r.error)?.error;
    }
  }

  return {
    metrics: {
      views: extractMetricValue(data, "views"),
      reach: extractMetricValue(data, "reach"),
      likes: extractMetricValue(data, "likes"),
      comments: extractMetricValue(data, "comments"),
      saved: extractMetricValue(data, "saved"),
      shares: extractMetricValue(data, "shares"),
      total_interactions: extractMetricValue(data, "total_interactions"),
      avg_watch_time_ms: extractMetricValue(data, "ig_reels_avg_watch_time"),
      total_watch_time_ms: extractMetricValue(
        data,
        "ig_reels_video_view_total_time",
      ),
    },
    warning,
  };
}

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

    const adminClient = createClient(supabaseUrl, supabaseServiceKey);

    const { data: accountRow, error: accErr } = await adminClient
      .from("instagram_accounts")
      .select("*")
      .eq("user_id", user.id)
      .maybeSingle();

    if (accErr || !accountRow) {
      return new Response(
        JSON.stringify({ error: "No connected Instagram account found" }),
        {
          status: 404,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const { data: tokenRow, error: tokErr } = await adminClient
      .from("instagram_tokens")
      .select("access_token")
      .eq("ig_user_id", accountRow.ig_user_id)
      .maybeSingle();

    if (tokErr || !tokenRow?.access_token) {
      return new Response(
        JSON.stringify({ error: "Missing Instagram access token" }),
        {
          status: 401,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const accessToken: string = tokenRow.access_token;
    const igUserId: string = accountRow.ig_user_id;

    // 1. Refresh live profile stats
    const profileUrl = new URL(`https://graph.facebook.com/v27.0/${igUserId}`);
    profileUrl.searchParams.set(
      "fields",
      "id,username,name,biography,profile_picture_url,followers_count,follows_count,media_count",
    );
    profileUrl.searchParams.set("access_token", accessToken);

    const profileRes = await fetch(profileUrl.toString());
    const profileJson = await profileRes.json();

    const followersCount = Number(
      profileJson.followers_count ?? accountRow.followers_count ?? 0,
    );

    const updatedAccount = {
      ...accountRow,
      username: profileJson.username ?? accountRow.username,
      name: profileJson.name ?? accountRow.name,
      profile_picture_url:
        profileJson.profile_picture_url ?? accountRow.profile_picture_url,
      followers_count: followersCount,
      follows_count: profileJson.follows_count ?? accountRow.follows_count ?? 0,
      media_count: profileJson.media_count ?? accountRow.media_count ?? 0,
      updated_at: new Date().toISOString(),
    };

    if (profileRes.ok && profileJson.id) {
      await adminClient
        .from("instagram_accounts")
        .update({
          username: updatedAccount.username,
          name: updatedAccount.name,
          profile_picture_url: updatedAccount.profile_picture_url,
          followers_count: updatedAccount.followers_count,
          follows_count: updatedAccount.follows_count,
          media_count: updatedAccount.media_count,
          updated_at: updatedAccount.updated_at,
        })
        .eq("user_id", user.id);
    }

    // 2. Fetch up to 50 recent posts & Reels across pages
    const rawMedia: Array<Record<string, unknown>> = [];
    let nextUrl: string | null = (() => {
      const u = new URL(`https://graph.facebook.com/v27.0/${igUserId}/media`);
      u.searchParams.set(
        "fields",
        "id,caption,media_type,media_product_type,permalink,thumbnail_url,media_url,timestamp,like_count,comments_count",
      );
      u.searchParams.set("limit", "25");
      u.searchParams.set("access_token", accessToken);
      return u.toString();
    })();

    while (nextUrl && rawMedia.length < 50) {
      const mediaRes = await fetch(nextUrl);
      const mediaJson = await mediaRes.json();
      if (!mediaRes.ok || !Array.isArray(mediaJson.data)) break;
      rawMedia.push(...mediaJson.data);
      nextUrl =
        typeof mediaJson?.paging?.next === "string"
          ? mediaJson.paging.next
          : null;
    }

    // 3. Fetch insights in batches of 10 so all videos/posts get full metrics
    const enrichedMedia: Array<Record<string, unknown>> = [];
    let firstWarning: string | undefined;

    for (let i = 0; i < rawMedia.length; i += 10) {
      const batch = rawMedia.slice(i, i + 10);
      const batchResults = await Promise.all(
        batch.map(async (item) => {
          const id = String(item.id);
          const productType = String(
            item.media_product_type ?? item.media_type ?? "",
          );
          const isReel = productType === "REELS" || item.media_type === "VIDEO";
          const { metrics: insights, warning } = await fetchMediaInsights(
            id,
            isReel,
            accessToken,
          );
          if (!firstWarning && warning) firstWarning = warning;

          const likes = Math.max(
            Number(item.like_count ?? 0),
            insights.likes,
          );
          const comments = Math.max(
            Number(item.comments_count ?? 0),
            insights.comments,
          );
          const reach = insights.reach;
          const views = insights.views > 0 ? insights.views : reach;
          const interactions =
            insights.total_interactions > 0
              ? insights.total_interactions
              : likes + comments + insights.saved + insights.shares;

          const denominator =
            reach > 0 ? reach : views > 0 ? views : followersCount;
          const engagementRate =
            denominator > 0
              ? Number(((interactions / denominator) * 100).toFixed(2))
              : 0;

          return {
            id,
            caption: String(item.caption ?? ""),
            media_type: String(item.media_type ?? ""),
            media_product_type: productType,
            is_reel: isReel,
            permalink: String(item.permalink ?? ""),
            thumbnail_url: String(item.thumbnail_url ?? item.media_url ?? ""),
            media_url: String(item.media_url ?? item.permalink ?? ""),
            timestamp: String(item.timestamp ?? ""),
            views,
            reach,
            likes,
            comments,
            saved: insights.saved,
            shares: insights.shares,
            total_interactions: interactions,
            engagement_rate: engagementRate,
            avg_watch_time_ms: insights.avg_watch_time_ms,
            total_watch_time_ms: insights.total_watch_time_ms,
          };
        }),
      );
      enrichedMedia.push(...batchResults);
    }

    // 4. Fetch 28-day account-level insights
    const nowSec = Math.floor(Date.now() / 1000);
    const twentyEightDaysAgoSec = nowSec - 28 * 24 * 60 * 60;

    let accountViews28d = 0;
    let accountsEngaged28d = 0;
    let totalInteractions28d = 0;
    let accountReach28d = 0;
    let dailyReach: Array<{ date: string; reach: number }> = [];

    try {
      const totalValUrl = new URL(
        `https://graph.facebook.com/v27.0/${igUserId}/insights`,
      );
      totalValUrl.searchParams.set(
        "metric",
        "views,accounts_engaged,total_interactions",
      );
      totalValUrl.searchParams.set("period", "day");
      totalValUrl.searchParams.set("metric_type", "total_value");
      totalValUrl.searchParams.set("since", String(twentyEightDaysAgoSec));
      totalValUrl.searchParams.set("until", String(nowSec));
      totalValUrl.searchParams.set("access_token", accessToken);

      const tvRes = await fetch(totalValUrl.toString());
      const tvJson = await tvRes.json();
      if (tvRes.ok && Array.isArray(tvJson.data)) {
        accountViews28d = extractMetricValue(tvJson.data, "views");
        accountsEngaged28d = extractMetricValue(tvJson.data, "accounts_engaged");
        totalInteractions28d = extractMetricValue(
          tvJson.data,
          "total_interactions",
        );
      }

      const reachSeriesUrl = new URL(
        `https://graph.facebook.com/v27.0/${igUserId}/insights`,
      );
      reachSeriesUrl.searchParams.set("metric", "reach");
      reachSeriesUrl.searchParams.set("period", "day");
      reachSeriesUrl.searchParams.set("metric_type", "time_series");
      reachSeriesUrl.searchParams.set("since", String(twentyEightDaysAgoSec));
      reachSeriesUrl.searchParams.set("until", String(nowSec));
      reachSeriesUrl.searchParams.set("access_token", accessToken);

      const rsRes = await fetch(reachSeriesUrl.toString());
      const rsJson = await rsRes.json();
      if (rsRes.ok && Array.isArray(rsJson.data)) {
        accountReach28d = extractMetricValue(rsJson.data, "reach");
        const reachMetric = (rsJson.data as InsightMetric[]).find(
          (m) => m.name === "reach",
        );
        if (reachMetric?.values) {
          dailyReach = reachMetric.values.slice(-10).map((v) => ({
            date: String(v.end_time ?? ""),
            reach: typeof v.value === "number" ? v.value : 0,
          }));
        }
      }
    } catch {
      // Fallback to media sums below
    }

    const mediaTotalViews = enrichedMedia.reduce(
      (s, m) => s + Number(m.views ?? 0),
      0,
    );
    const mediaTotalReach = enrichedMedia.reduce(
      (s, m) => s + Number(m.reach ?? 0),
      0,
    );
    const mediaTotalInteractions = enrichedMedia.reduce(
      (s, m) => s + Number(m.total_interactions ?? 0),
      0,
    );

    const totalViews =
      accountViews28d > 0 ? accountViews28d : mediaTotalViews;
    const totalReach =
      accountReach28d > 0 ? accountReach28d : mediaTotalReach;
    const totalInteractions =
      totalInteractions28d > 0 ? totalInteractions28d : mediaTotalInteractions;

    const avgEngagementRate =
      enrichedMedia.length > 0
        ? Number(
            (
              enrichedMedia.reduce(
                (s, m) => s + Number(m.engagement_rate ?? 0),
                0,
              ) / enrichedMedia.length
            ).toFixed(2),
          )
        : totalReach > 0
          ? Number(((totalInteractions / totalReach) * 100).toFixed(2))
          : 0;

    const summary = {
      total_views: totalViews,
      total_reach: totalReach,
      accounts_engaged: accountsEngaged28d,
      total_interactions: totalInteractions,
      avg_engagement_rate: avgEngagementRate,
    };

    return new Response(
      JSON.stringify({
        account: updatedAccount,
        summary,
        daily_reach: dailyReach,
        media: enrichedMedia,
        insights_warning: firstWarning ?? null,
        fetched_at: new Date().toISOString(),
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});