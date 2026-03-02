import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { create } from 'https://deno.land/x/djwt@v2.8/mod.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.0'

// Get allowed origin from environment (defaults to * for development)
const ALLOWED_ORIGIN = Deno.env.get('ALLOWED_ORIGIN') || '*'

const corsHeaders = {
  'Access-Control-Allow-Origin': ALLOWED_ORIGIN,
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}

serve(async (req) => {
  // Handle CORS
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // 1. Verify admin authentication
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) {
      return new Response(
        JSON.stringify({ error: 'Missing authorization header' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: authHeader } } }
    )

    // Verify user is admin
    const { data: { user }, error: authError } = await supabaseClient.auth.getUser()
    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: 'Unauthorized' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Check if user has admin role (you'd set this in your agents table)
    const { data: agent, error: agentError } = await supabaseClient
      .from('agents')
      .select('role')
      .eq('id', user.id)
      .single()

    if (agentError || agent?.role !== 'admin') {
      return new Response(
        JSON.stringify({ error: 'Admin access required' }),
        { status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // 2. Parse request
    const { agent_id, form, expiry_days = 7 } = await req.json()

    // 3. Validate inputs
    if (!agent_id || !form) {
      return new Response(
        JSON.stringify({ error: 'Missing required fields: agent_id, form' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    if (!['flats', 'tenants'].includes(form)) {
      return new Response(
        JSON.stringify({ error: 'Invalid form type. Must be "flats" or "tenants"' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Verify agent exists
    const { data: targetAgent, error: targetAgentError } = await supabaseClient
      .from('agents')
      .select('id, name, email')
      .eq('id', agent_id)
      .single()

    if (targetAgentError || !targetAgent) {
      return new Response(
        JSON.stringify({ error: 'Agent not found' }),
        { status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // 4. Generate JWT token
    const SECRET_KEY = Deno.env.get('JWT_SECRET_KEY')
    if (!SECRET_KEY) {
      throw new Error('JWT_SECRET_KEY not configured')
    }

    const now = Math.floor(Date.now() / 1000)
    const exp = now + (expiry_days * 24 * 60 * 60)

    const payload = {
      agent_id,
      form,
      exp,
      iat: now,
      jti: crypto.randomUUID(), // Unique token ID for tracking
    }

    const token = await create(
      { alg: 'HS256', typ: 'JWT' },
      payload,
      SECRET_KEY
    )

    // 5. Log token generation for audit
    await supabaseClient
      .from('intake_tokens')
      .insert({
        token_id: payload.jti,
        agent_id,
        form_type: form,
        generated_by: user.id,
        expires_at: new Date(exp * 1000).toISOString(),
        status: 'active'
      })

    // 6. Generate link
    const baseUrl = Deno.env.get('FRONTEND_URL') || 'https://app.example.com'
    const link = `${baseUrl}/intake/${form}?token=${token}`

    return new Response(
      JSON.stringify({
        success: true,
        link,
        agent: {
          id: targetAgent.id,
          name: targetAgent.name,
          email: targetAgent.email
        },
        form_type: form,
        expires_at: new Date(exp * 1000).toISOString(),
        expires_in_days: expiry_days,
        token_id: payload.jti
      }),
      {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      }
    )

  } catch (error) {
    console.error('Error generating link:', error)
    return new Response(
      JSON.stringify({
        error: 'Internal server error',
        message: error.message
      }),
      {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      }
    )
  }
})
