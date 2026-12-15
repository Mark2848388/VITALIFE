import { createClient } from 'npm:@supabase/supabase-js@2'

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), {
  status, headers: { ...cors, 'Content-Type': 'application/json' },
})

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405)

  const authHeader = req.headers.get('Authorization') ?? ''
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : ''
  if (!token) return json({ error: 'Authentication required' }, 401)

  const supabaseUrl = Deno.env.get('SUPABASE_URL')!
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? Deno.env.get('SUPABASE_PUBLISHABLE_KEY')
  if (!anonKey) return json({ error: 'Supabase auth is not configured' }, 500)

  const authClient = createClient(supabaseUrl, anonKey, { auth: { persistSession: false } })
  const { data: userData, error: authError } = await authClient.auth.getUser(token)
  if (authError || !userData.user) return json({ error: 'Invalid session' }, 401)

  let body: { message?: string; context?: string }
  try { body = await req.json() } catch { return json({ error: 'Invalid JSON body' }, 400) }
  const message = (body.message ?? '').trim()
  if (!message || message.length > 4000) return json({ error: 'Message must contain 1–4000 characters' }, 400)

  const system = `You are VITALIFE AI, a supportive assistant for habits, learning, sports training and food logging. Reply in the user's language. Be practical and concise. Do not diagnose, prescribe treatment, recommend extreme diets, or encourage unsafe training. Nutrition and exercise numbers are estimates, not medical advice. Ask for missing context instead of inventing personal data. Context: ${(body.context ?? 'VITALIFE').slice(0, 1200)}`
  const response = await fetch('https://throbbing-grass-315c.claudebote8.workers.dev/v1/chat/completions', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      model: '@cf/openai/gpt-oss-120b',
      messages: [{ role: 'system', content: system }, { role: 'user', content: message }],
      temperature: 0.5,
      max_tokens: 900,
    }),
  })
  if (!response.ok) {
    const detail = (await response.text()).slice(0, 500)
    console.error('Cloudflare Worker error', response.status, detail)
    return json({ error: `AI provider returned ${response.status}` }, 502)
  }
  const result = await response.json()
  const reply = result?.choices?.[0]?.message?.content
  if (typeof reply !== 'string' || !reply.trim()) return json({ error: 'AI provider returned an empty response' }, 502)
  return json({ reply: reply.trim(), model: '@cf/openai/gpt-oss-120b' })
})
