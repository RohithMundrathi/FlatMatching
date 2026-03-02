import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { verify } from 'https://deno.land/x/djwt@v2.8/mod.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.0'
import { z } from 'https://deno.land/x/zod@v3.22.4/mod.ts'

// Get allowed origin from environment (defaults to * for development)
const ALLOWED_ORIGIN = Deno.env.get('ALLOWED_ORIGIN') || '*'

const corsHeaders = {
  'Access-Control-Allow-Origin': ALLOWED_ORIGIN,
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}

// Validation schemas
const flatsSchema = z.object({
  flat_no: z.string().min(1).max(20),
  bhk_type: z.number().int().min(1).max(5),
  rent: z.number().positive().max(1000000),
  sft: z.number().positive().max(10000),
  facing: z.enum(['N', 'S', 'E', 'W', 'NE', 'NW', 'SE', 'SW']),
  location: z.string().min(1).max(200),
  amenities: z.array(z.string()).optional(),
  floor: z.number().int().optional(),
  available_from: z.string().datetime().optional(),
  deposit: z.number().positive().optional(),
  furnishing: z.enum(['Fully', 'Semi', 'Unfurnished']).optional(),
  photos: z.array(z.string().url()).optional(),
})

const tenantsSchema = z.object({
  name: z.string().min(2).max(100),
  phone: z.string().regex(/^\+?[1-9]\d{9,14}$/),
  email: z.string().email().optional(),
  bhk_preference: z.number().int().min(1).max(5),
  budget_min: z.number().positive(),
  budget_max: z.number().positive(),
  move_in_date: z.string().datetime().optional(),
  occupation: z.string().optional(),
  family_size: z.number().int().positive().optional(),
  preferred_locations: z.array(z.string()).optional(),
  preferences: z.object({
    pet_friendly: z.boolean().optional(),
    parking_required: z.boolean().optional(),
    furnishing_preference: z.enum(['Fully', 'Semi', 'Unfurnished', 'Any']).optional(),
  }).optional(),
})

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { token, formData } = await req.json()

    // 1. Verify JWT token
    const SECRET_KEY = Deno.env.get('JWT_SECRET_KEY')
    if (!SECRET_KEY) {
      throw new Error('JWT_SECRET_KEY not configured')
    }

    let decoded: any

    try {
      decoded = await verify(token, SECRET_KEY, 'HS256')
    } catch (e) {
      return new Response(
        JSON.stringify({
          error: 'Invalid or expired token',
          code: 'TOKEN_INVALID'
        }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const { agent_id, form, jti } = decoded

    // 2. Initialize Supabase client with service role
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    )

    // 3. Check token hasn't been revoked
    const { data: tokenRecord, error: tokenError } = await supabaseAdmin
      .from('intake_tokens')
      .select('status, used_count')
      .eq('token_id', jti)
      .single()

    if (tokenError || !tokenRecord || tokenRecord.status !== 'active') {
      return new Response(
        JSON.stringify({
          error: 'Token has been revoked or expired',
          code: 'TOKEN_REVOKED'
        }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // 4. Validate form type
    if (!['flats', 'tenants'].includes(form)) {
      return new Response(
        JSON.stringify({ error: 'Invalid form type', code: 'FORM_TYPE_INVALID' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // 5. Validate form data
    const schema = form === 'flats' ? flatsSchema : tenantsSchema
    const validation = schema.safeParse(formData)

    if (!validation.success) {
      return new Response(
        JSON.stringify({
          error: 'Validation failed',
          code: 'VALIDATION_ERROR',
          details: validation.error.format()
        }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const validatedData = validation.data

    // 6. Insert into staging table
    const { data: stagingRecord, error: stagingError } = await supabaseAdmin
      .from('staging_intakes')
      .insert({
        agent_id,
        form_type: form,
        data: validatedData,
        token_id: jti,
        received_at: new Date().toISOString(),
        status: 'pending'
      })
      .select()
      .single()

    if (stagingError) {
      console.error('Staging insert error:', stagingError)
      throw new Error('Failed to save submission')
    }

    // 7. Call appropriate UPSERT function
    const rpcFunction = form === 'flats'
      ? 'upsert_flat_from_staging'
      : 'upsert_tenant_from_staging'

    const { data: upsertResult, error: upsertError } = await supabaseAdmin
      .rpc(rpcFunction, { staging_id: stagingRecord.id })

    if (upsertError) {
      console.error('UPSERT error:', upsertError)

      // Mark staging as failed
      await supabaseAdmin
        .from('staging_intakes')
        .update({
          status: 'failed',
          error_message: upsertError.message
        })
        .eq('id', stagingRecord.id)

      // Return specific error to client
      return new Response(
        JSON.stringify({
          error: upsertError.message,
          code: upsertError.code || 'DB_ERROR',
          details: upsertError.details,
          hint: upsertError.hint
        }),
        {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        }
      )
    }

    // 8. Update token usage count
    await supabaseAdmin
      .from('intake_tokens')
      .update({
        used_count: (tokenRecord.used_count || 0) + 1,
        last_used_at: new Date().toISOString()
      })
      .eq('token_id', jti)

    // 9. If tenant, trigger matching algorithm
    let matches = null
    if (form === 'tenants' && upsertResult) {
      const tenantId = upsertResult[0]?.tenant_id

      if (tenantId) {
        const { data: matchData } = await supabaseAdmin
          .rpc('find_matches_for_tenant', { p_tenant_id: tenantId })

        matches = matchData

        // Assign to appropriate agent based on match quality
        if (matches && matches.length > 0) {
          // Get best match score
          const bestScore = Math.max(...matches.map((m: any) => m.match_score))

          // Assign to specialist agent if high-quality matches found
          if (bestScore >= 80) {
            const specialistAgent = await getSpecialistAgent(supabaseAdmin, validatedData.preferred_locations)

            if (specialistAgent) {
              await supabaseAdmin
                .from('tenants')
                .update({
                  assigned_agent_id: specialistAgent,
                  assignment_priority: 'high'
                })
                .eq('id', tenantId)
            }
          }
        }
      }
    }

    // 10. Return success response
    return new Response(
      JSON.stringify({
        success: true,
        staging_id: stagingRecord.id,
        record_id: upsertResult?.[0]?.flat_id || upsertResult?.[0]?.tenant_id,
        form_type: form,
        matches: matches ? {
          count: matches.length,
          top_matches: matches.slice(0, 3)
        } : null,
        message: `${form === 'flats' ? 'Flat' : 'Tenant'} submitted successfully`
      }),
      {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      }
    )

  } catch (error) {
    console.error('Submission error:', error)
    return new Response(
      JSON.stringify({
        error: 'Server error',
        code: 'INTERNAL_ERROR',
        message: error instanceof Error ? error.message : 'Unknown error'
      }),
      {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      }
    )
  }
})

// Helper: Get specialist agent based on location
async function getSpecialistAgent(supabase: any, locations?: string[]): Promise<string | null> {
  if (!locations || locations.length === 0) {
    // Return default agent with lowest workload
    const { data } = await supabase
      .from('agents')
      .select('id')
      .eq('role', 'agent')
      .eq('status', 'active')
      .order('workload', { ascending: true })
      .limit(1)
      .single()

    return data?.id || null
  }

  // Find agent with expertise in preferred locations
  const { data } = await supabase
    .from('agents')
    .select('id')
    .contains('specialty_locations', locations)
    .eq('status', 'active')
    .order('workload', { ascending: true })
    .limit(1)
    .single()

  return data?.id || null
}
