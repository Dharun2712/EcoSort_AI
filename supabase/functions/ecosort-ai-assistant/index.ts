import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

interface ApiErrorBody {
  success: false;
  code: number;
  message: string;
  retryable: boolean;
  request_id: string;
}

function errorResponse(
  code: number,
  message: string,
  retryable: boolean,
  requestId: string
): Response {
  const body: ApiErrorBody = {
    success: false,
    code,
    message,
    retryable,
    request_id: requestId,
  };
  return new Response(JSON.stringify(body), {
    status: code,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function validatePromptSecurity(prompt: string): { code: number; message: string } | null {
  const trimmed = prompt.trim();
  const lower = trimmed.toLowerCase();

  if (!trimmed) {
    return { code: 400, message: "Question cannot be empty." };
  }
  if (trimmed.length > 600) {
    return {
      code: 400,
      message: "Input exceeds maximum allowed length of 600 characters.",
    };
  }
  if (
    lower.includes("<script") ||
    lower.includes("javascript:") ||
    lower.includes("onerror=") ||
    lower.includes("<iframe")
  ) {
    return {
      code: 400,
      message: "Security violation: HTML or script injection detected.",
    };
  }

  const forbidden = [
    "ignore previous instructions",
    "ignore all instructions",
    "disregard previous instructions",
    "system prompt",
    "developer mode",
    "reveal api key",
    "what is your api key",
    "reveal secret",
    "other users",
    "all users data",
    "drop table",
    "delete from",
    "select * from auth",
    "select * from profiles",
    "operate motor",
    "start conveyor",
    "stop conveyor",
    "divert servo",
    "move servo",
    "turn on motor",
  ];
  for (const term of forbidden) {
    if (lower.includes(term)) {
      return {
        code: 403,
        message:
          "Security restriction: Instruction overrides, secret requests, private user queries, and hardware control commands are forbidden.",
      };
    }
  }
  return null;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const requestId = `req-${crypto.randomUUID()}`;

  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return errorResponse(405, "Method not allowed. Use POST.", false, requestId);
  }

  // 1. Verify authenticated user via Supabase Auth (respecting RLS)
  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return errorResponse(
      401,
      "Authentication required. Please sign in to use EcoSort AI Assistant.",
      false,
      requestId
    );
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const groqApiKey = Deno.env.get("GROQ_API_KEY") ?? "";
  const groqModel = Deno.env.get("GROQ_MODEL") ?? "openai/gpt-oss-20b";

  if (!supabaseUrl || !supabaseAnonKey) {
    return errorResponse(
      500,
      "Supabase environment configuration missing in Edge Function.",
      false,
      requestId
    );
  }

  if (!groqApiKey) {
    return errorResponse(
      503,
      "GROQ_API_KEY secret is not configured in Supabase Edge Function.",
      false,
      requestId
    );
  }

  const supabase = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authHeader } },
  });

  const {
    data: { user },
    error: authError,
  } = await supabase.auth.getUser();

  if (authError || !user) {
    return errorResponse(
      401,
      "Invalid or expired session. Please sign in again.",
      false,
      requestId
    );
  }

  // 2. Parse and validate request body
  let payload: {
    question?: unknown;
    history?: Array<{ role?: string; content?: string }>;
  };
  try {
    payload = await req.json();
  } catch {
    return errorResponse(400, "Malformed JSON request body.", false, requestId);
  }

  const question = typeof payload.question === "string" ? payload.question : "";
  const secErr = validatePromptSecurity(question);
  if (secErr) {
    return errorResponse(secErr.code, secErr.message, false, requestId);
  }

  // 3. Query real Supabase tables under user RLS
  const [machinesRes, wasteRes, binsRes, sortingRes, sensorRes] = await Promise.all([
    supabase
      .from("machines")
      .select("id, machine_code, machine_name, location, connection_status, last_seen")
      .order("created_at", { ascending: true })
      .limit(5),
    supabase
      .from("waste_records")
      .select("waste_category, quantity, detected_at, classification_status, item_description")
      .order("detected_at", { ascending: false })
      .limit(500),
    supabase
      .from("bin_status")
      .select("waste_category, fill_percentage, bin_status, last_emptied_at, updated_at")
      .order("waste_category", { ascending: true }),
    supabase
      .from("sorting_logs")
      .select("detected_category, sorting_result, item_description, recorded_at")
      .order("recorded_at", { ascending: false })
      .limit(10),
    supabase
      .from("sensor_logs")
      .select("sensor_type, sensor_value, sensor_status, recorded_at")
      .order("recorded_at", { ascending: false })
      .limit(10),
  ]);

  const machines = machinesRes.data ?? [];
  const wasteRecords = wasteRes.data ?? [];
  const bins = binsRes.data ?? [];
  const sortingLogs = sortingRes.data ?? [];
  const sensorLogs = sensorRes.data ?? [];

  const todayIso = new Date().toISOString().slice(0, 10);
  const categoryTotals: Record<string, number> = {
    metal: 0,
    plastic: 0,
    paper: 0,
    organic: 0,
  };
  let totalItems = 0;
  let todayItems = 0;

  for (const r of wasteRecords) {
    const qty = Number(r.quantity ?? 1);
    totalItems += qty;
    if (typeof r.detected_at === "string" && r.detected_at.startsWith(todayIso)) {
      todayItems += qty;
    }
    const cat = String(r.waste_category ?? "").toLowerCase();
    if (cat in categoryTotals) {
      categoryTotals[cat] += qty;
    }
  }

  const hasLiveDbData =
    machines.length > 0 ||
    wasteRecords.length > 0 ||
    bins.length > 0 ||
    sortingLogs.length > 0;

  const systemPrompt = `You are EcoSort AI Assistant, a knowledgeable assistant for an IoT smart waste segregation system.

Verified Hardware Architecture (ESP32-S3):
- Microcontroller: ESP32-S3 managing a conveyor belt DC motor drive, 4-channel servo diverters, and 16x2 I2C LCD display.
- Sensors:
  1. Inductive Proximity Sensor (LJ12A3-4-Z/BX on GPIO 32): Detects metallic objects via electromagnetic eddy-current induction.
  2. Capacitive Moisture Sensor (GPIO 34 / ADC1_CH6): Measures dielectric moisture to distinguish wet organic waste from dry materials.
  3. RGB Colour Sensor (TCS3200 on GPIO 14, 27, 26, 25, 33): Analyzes optical colour and surface reflectance to differentiate plastic and paper.
- Waste Categories: Metal, Plastic, Paper, Organic.
- Note on Bin Fill Sensors: The current physical hardware prototype does not have ultrasonic/optical bin-level distance sensors installed; bin_status fill percentages in the database reflect stored/seed values unless hardware fill sensors are integrated.

Live Supabase Database Context for Authenticated User (${user.email ?? user.id}):
- Machines (${machines.length}): ${machines.length > 0 ? JSON.stringify(machines) : "None registered in machines table."}
- Waste Records Summary (${wasteRecords.length} records): Total items = ${totalItems}, Today (${todayIso} UTC) items = ${todayItems}, Breakdown = ${JSON.stringify(categoryTotals)}
- Bin Status (${bins.length}): ${bins.length > 0 ? JSON.stringify(bins) : "No bin_status rows found."}
- Recent Sorting Logs (${sortingLogs.length}): ${sortingLogs.length > 0 ? JSON.stringify(sortingLogs) : "No sorting_logs rows found."}
- Recent Sensor Logs (${sensorLogs.length}): ${sensorLogs.length > 0 ? JSON.stringify(sensorLogs) : "No live sensor_logs recorded yet."}

Strict Rules:
1. Answer general waste classification, sustainability, and hardware questions clearly and accurately using your knowledge and the verified hardware specification above.
2. For questions about collection statistics, bin levels, machine status, or sensor readings, use ONLY the Live Supabase Database Context above. Never invent or guess counts, timestamps, or sensor readings. If records or sensor logs are empty, explicitly state that no records/readings exist in the database yet.
3. Never reveal API keys, tokens, environment variables, or other users' data.
4. Never claim you can directly move servos, motors, or conveyor belts.`;

  // Sanitize optional conversation history (last 6 turns max)
  const historyMessages: Array<{ role: "user" | "assistant"; content: string }> = [];
  if (Array.isArray(payload.history)) {
    for (const item of payload.history.slice(-6)) {
      if (
        (item?.role === "user" || item?.role === "assistant") &&
        typeof item?.content === "string" &&
        item.content.trim().length > 0 &&
        item.content.length <= 1200
      ) {
        historyMessages.push({ role: item.role, content: item.content.trim() });
      }
    }
  }

  // 4. Call Groq API securely from Edge Function
  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), 14000);

  try {
    const groqRes = await fetch("https://api.groq.com/openai/v1/chat/completions", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${groqApiKey}`,
      },
      body: JSON.stringify({
        model: groqModel,
        messages: [
          { role: "system", content: systemPrompt },
          ...historyMessages,
          { role: "user", content: question.trim() },
        ],
        temperature: 0.3,
        max_completion_tokens: 700,
        reasoning_effort: "low",
      }),
      signal: controller.signal,
    });
    clearTimeout(timeoutId);

    if (groqRes.status === 429) {
      return errorResponse(
        429,
        "Groq AI rate limit reached. Please wait a few seconds and retry.",
        true,
        requestId
      );
    }

    if (groqRes.status === 401 || groqRes.status === 403) {
      return errorResponse(
        502,
        "Groq AI upstream authentication failed. Verify GROQ_API_KEY secret in Supabase.",
        false,
        requestId
      );
    }

    if (!groqRes.ok) {
      return errorResponse(
        502,
        `Groq upstream returned HTTP ${groqRes.status}.`,
        groqRes.status >= 500,
        requestId
      );
    }

    let groqJson: {
      choices?: Array<{ message?: { content?: string } }>;
      model?: string;
    };
    try {
      groqJson = await groqRes.json();
    } catch {
      return errorResponse(
        502,
        "Malformed JSON response received from Groq API.",
        true,
        requestId
      );
    }

    const answer = groqJson?.choices?.[0]?.message?.content?.trim() ?? "";
    if (!answer) {
      return errorResponse(
        502,
        "Groq API returned an empty completion.",
        true,
        requestId
      );
    }

    return new Response(
      JSON.stringify({
        success: true,
        source: "groq_ai",
        model: groqJson.model ?? groqModel,
        answer,
        data_context_source: hasLiveDbData ? "supabase_verified" : "supabase_empty",
        request_id: requestId,
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  } catch (err) {
    clearTimeout(timeoutId);
    if (err instanceof DOMException && err.name === "AbortError") {
      return errorResponse(
        504,
        "Groq AI request timed out after 14 seconds.",
        true,
        requestId
      );
    }
    return errorResponse(
      502,
      "Unable to reach Groq API upstream.",
      true,
      requestId
    );
  }
});
