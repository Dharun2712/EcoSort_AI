# EcoSort AI — Supabase Edge Function Deployment & Verification Guide

## 1. Root Cause of Previous Groq AI Failure
1. **Deprecated Model (`HTTP 404 Not Found`)**: The previously configured model `llama-3.1-8b-instant` is no longer present in the Groq account's active `/openai/v1/models` list, causing `https://api.groq.com/openai/v1/chat/completions` to return `404 Not Found`.
2. **Client-Side API Key Exposure**: Direct client-to-Groq calls exposed `GROQ_API_KEY` inside the Flutter app bundle instead of keeping it inside a Supabase Edge Function secret.

---

## 2. Architecture Implemented
```
Flutter App (GroqAiService)
   │  POST /functions/v1/ecosort-ai-assistant
   │  Header: Authorization: Bearer <Supabase User JWT>
   ▼
Supabase Edge Function (supabase/functions/ecosort-ai-assistant/index.ts)
   ├─ Validates user JWT via supabase.auth.getUser()
   ├─ Queries live RLS-protected tables (machines, waste_records, bin_status, sorting_logs, sensor_logs)
   ├─ Reads Deno.env.get("GROQ_API_KEY") (never exposed to Flutter)
   └─ Calls Groq API (model: openai/gpt-oss-20b, reasoning_effort: low)
```

---

## 3. Deploy the Edge Function & Set Secret

Run these commands from `e:\projects\EcoSort_AI`:

```powershell
# 1. Authenticate Supabase CLI (opens browser login)
npx supabase login

# 2. Link to your Supabase project
npx supabase link --project-ref jrijmndjwkcgghyqpevj

# 3. Store GROQ_API_KEY securely as an Edge Function secret
npx supabase secrets set GROQ_API_KEY=<YOUR_GROQ_API_KEY> GROQ_MODEL=openai/gpt-oss-20b

# 4. Deploy the Edge Function
npx supabase functions deploy ecosort-ai-assistant --no-verify-jwt
```

*(Note: `--no-verify-jwt` is safe here because the Edge Function itself verifies the user's Supabase JWT via `supabase.auth.getUser()` and returns standardized `401` JSON errors if invalid or missing.)*

---

## 4. Alternative: Deploy via Supabase Dashboard UI
1. Open [Supabase Edge Functions](https://supabase.com/dashboard/project/jrijmndjwkcgghyqpevj/functions).
2. Create a new Edge Function named **`ecosort-ai-assistant`**.
3. Paste the contents of [supabase/functions/ecosort-ai-assistant/index.ts](../supabase/functions/ecosort-ai-assistant/index.ts) and deploy.
4. Go to **Edge Functions → Manage Secrets** and add:
   - `GROQ_API_KEY` = `<YOUR_GROQ_API_KEY>`
   - `GROQ_MODEL` = `openai/gpt-oss-20b`
