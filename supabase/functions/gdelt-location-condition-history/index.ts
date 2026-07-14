import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

type Report = {
  title: string;
  url: string;
  source: string;
  snippet: string;
  published_at: string | null;
  season_signal: string;
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ error: "Method not allowed" }, 405);
  }

  try {
    console.log("Location condition request received");
    const body = await req.json();
    const listingId = clean(body.listing_id);
    const title = clean(body.title);
    const location = clean(body.location);
    const city = clean(body.city);
    const state = clean(body.state);
    console.log(
      `Location condition payload location="${location}" city="${city}" state="${state}"`,
    );

    if (!location && !city) {
      return json({ error: "Location or city is required." }, 400);
    }

    const queries = buildQueries({ location, city, state });
    const query = queries[0];
    const queryKey = stableKey([location, city, state]);
    const supabase = maybeSupabaseClient();

    const cached = supabase ? await getFreshCache(supabase, queryKey) : null;
    if (cached) {
      return json({
        query,
        summary: cached.summary,
        reports: cached.reports ?? [],
        from_cache: true,
      });
    }

    const { query: usedQuery, reports } = await fetchBestGdeltReports(queries);
    const summary = summarize(reports, location || city || "this location");

    if (supabase) {
      await supabase.from("location_condition_history_cache").upsert(
        {
          query_key: queryKey,
          listing_id: listingId || null,
          title: title || null,
          location: location || city || "Unknown location",
          city: city || null,
          state: state || null,
          query: usedQuery,
          summary,
          reports,
          source: "gdelt",
          fetched_at: new Date().toISOString(),
        },
        { onConflict: "query_key" },
      ).then(() => undefined).catch((error) => {
        console.warn("Location condition cache skipped", error);
      });
    }

    return json({ query: usedQuery, summary, reports, from_cache: false });
  } catch (error) {
    console.error("Location condition history failed", error);
    return json(
      {
        error: "Location condition history could not be loaded.",
        details: `${error}`,
      },
      500,
    );
  }
});

function maybeSupabaseClient() {
  const url = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!url || !serviceRoleKey) {
    console.warn(
      "Location condition cache disabled: SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is missing.",
    );
    return null;
  }
  return createClient(url, serviceRoleKey);
}

async function getFreshCache(supabase: ReturnType<typeof createClient>, key: string) {
  const since = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();
  try {
    const { data } = await supabase
      .from("location_condition_history_cache")
      .select("summary,reports,fetched_at")
      .eq("query_key", key)
      .gte("fetched_at", since)
      .maybeSingle();
    return data;
  } catch (error) {
    console.warn("Location condition cache read skipped", error);
    return null;
  }
}

async function fetchGdeltReports(query: string): Promise<Report[]> {
  console.log(`GDELT query: ${query}`);
  const url = new URL("https://api.gdeltproject.org/api/v2/doc/doc");
  url.searchParams.set("query", query);
  url.searchParams.set("mode", "artlist");
  url.searchParams.set("format", "json");
  url.searchParams.set("maxrecords", "15");
  url.searchParams.set("sort", "datedesc");

  const response = await fetch(url);
  if (!response.ok) {
    console.warn(`GDELT request skipped with status ${response.status}`);
    return [];
  }

  const payload = await response.json();
  const articles = Array.isArray(payload.articles) ? payload.articles : [];
  console.log(`GDELT articles returned: ${articles.length}`);
  return articles
    .map((item: Record<string, unknown>) => {
      const title = clean(item.title);
      const snippet = clean(item.snippet) || clean(item.seendate);
      const url = clean(item.url);
      return {
        title,
        url,
        source: clean(item.domain) || clean(item.sourceCollection) ||
          "Web report",
        snippet,
        published_at: parseGdeltDate(clean(item.seendate)),
        season_signal: seasonSignal(`${title} ${snippet}`),
      };
    })
    .filter((item: Report) => item.title && item.url)
    .sort((a: Report, b: Report) =>
      `${b.published_at ?? ""}`.localeCompare(`${a.published_at ?? ""}`)
    );
}

async function fetchBestGdeltReports(queries: string[]) {
  let firstReports: Report[] = [];
  for (const query of queries) {
    const reports = await fetchGdeltReports(query).catch((error) => {
      console.warn("GDELT query skipped", error);
      return [] as Report[];
    });
    if (firstReports.length === 0) firstReports = reports;
    if (reports.length > 0) return { query, reports };
  }
  return { query: queries[0], reports: firstReports };
}

function buildQueries(input: {
  location: string;
  city: string;
  state: string;
}) {
  const location = normalizePlace(input.location);
  const city = normalizePlace(input.city);
  const state = normalizePlace(input.state);
  const placeParts = [location, city, state, "Nigeria"]
    .filter(Boolean);
  const place = placeParts.join(" ");
  const cityState = [city, state, "Nigeria"].filter(Boolean).join(
    " ",
  );
  const stateOnly = [state, "Nigeria"].filter(Boolean).join(" ");
  const signals =
    `(flood OR flooding OR rain OR rainy OR drainage OR erosion OR waterlogged OR "dry season" OR "rainy season" OR road)`;
  return Array.from(
    new Set(
      [
        place ? `"${place}" ${signals}` : "",
        cityState && cityState !== place ? `"${cityState}" ${signals}` : "",
        location ? `"${location}" Nigeria ${signals}` : "",
        stateOnly ? `"${stateOnly}" ${signals}` : "",
      ].filter(Boolean),
    ),
  );
}

function normalizePlace(value: string) {
  return value
    .replace(/\s+/g, " ")
    .replace(/\b(close|street|estate|road|avenue)\b/gi, "")
    .trim();
}

function summarize(reports: Report[], location: string) {
  if (reports.length === 0) {
    return `No recent public weather-condition reports were found for ${location}. This does not prove the area is risk-free; inspect drainage, access roads and nearby resident feedback before committing.`;
  }
  const rainy = reports.filter((item) =>
    item.season_signal.toLowerCase().includes("rain")
  ).length;
  const dry = reports.filter((item) =>
    item.season_signal.toLowerCase().includes("dry")
  ).length;
  return `Found ${reports.length} public report${
    reports.length === 1 ? "" : "s"
  } connected to this location search. ${rainy} mention rainy/flood/drainage signals and ${dry} mention dry-season/access signals.`;
}

function seasonSignal(text: string) {
  const lower = text.toLowerCase();
  if (
    lower.includes("flood") ||
    lower.includes("rain") ||
    lower.includes("drainage") ||
    lower.includes("waterlogged")
  ) {
    return "Rainy season signal";
  }
  if (
    lower.includes("dry season") ||
    lower.includes("dust") ||
    lower.includes("erosion")
  ) {
    return "Dry season signal";
  }
  return "General location signal";
}

function parseGdeltDate(value: string) {
  if (!value) return null;
  return value.includes("T") ? value : value.replace(" ", "T");
}

function stableKey(parts: string[]) {
  return parts.map((part) => part.trim().toLowerCase()).filter(Boolean).join(
    "::",
  );
}

function clean(value: unknown) {
  return typeof value === "string" ? value.trim() : "";
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
    },
  });
}
