import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.0'

/**
 * embed-flat/index.ts
 *
 * Supabase Edge Function — Auto-generate and store an embedding
 * whenever a new flat is inserted (or when `embedding` is NULL).
 *
 * Called by a Supabase Database Webhook on the `flats` table (INSERT event).
 * Setup: Supabase Dashboard → Database → Webhooks → Create
 *   Table: flats | Event: INSERT | URL: this function's URL
 *
 * Alternatively, trigger it manually via HTTP POST with { flat_id: "uuid" }
 */

const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
    if (req.method === 'OPTIONS') {
        return new Response('ok', { headers: corsHeaders })
    }

    try {
        const supabaseAdmin = createClient(
            Deno.env.get('SUPABASE_URL') ?? '',
            Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
        )

        const openAiKey = Deno.env.get('OPENAI_API_KEY')
        if (!openAiKey) throw new Error('OPENAI_API_KEY not configured')

        // ── Determine flat ID ────────────────────────────────────
        // Supabase Database Webhook sends the new row as { type: "INSERT", record: {...} }
        // Manual calls send { flat_id: "uuid" }
        let flatId: string | null = null
        let flatRecord: Record<string, unknown> | null = null

        const body = await req.json().catch(() => ({}))

        if (body?.record) {
            // Database webhook payload
            flatRecord = body.record as Record<string, unknown>
            flatId = String(flatRecord.id ?? '')
        } else if (body?.flat_id) {
            // Manual trigger
            flatId = String(body.flat_id)
        }

        if (!flatId) {
            return new Response(
                JSON.stringify({ error: 'flat_id is required' }),
                { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
            )
        }

        // ── Fetch flat data if not already provided ──────────────
        if (!flatRecord) {
            const { data, error } = await supabaseAdmin
                .from('flats')
                .select('id, flat_no, bhk_type, location, rent, sft, facing, furnishing_type, amenities, notes, available')
                .eq('id', flatId)
                .single()

            if (error || !data) {
                return new Response(
                    JSON.stringify({ error: 'Flat not found', details: error?.message }),
                    { status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
                )
            }
            flatRecord = data
        }

        // flatRecord is guaranteed non-null here; narrow to a local typed const
        // eslint-disable-next-line @typescript-eslint/no-non-null-assertion
        const flat = flatRecord!

        // ── Build descriptive text for embedding ─────────────────
        const amenitiesList = Array.isArray(flat.amenities)
            ? (flat.amenities as string[]).join(', ')
            : ''

        const textToEmbed = [
            `${flat.bhk_type}BHK flat`,
            `Location: ${flat.location}`,
            `Rent: ₹${flat.rent} per month`,
            flat.sft ? `Size: ${flat.sft} sqft` : null,
            flat.facing ? `Facing: ${flat.facing}` : null,
            flat.furnishing_type ? `Furnishing: ${flat.furnishing_type}` : null,
            amenitiesList ? `Amenities: ${amenitiesList}` : null,
            flat.notes ? `Details: ${flat.notes}` : null,
        ]
            .filter(Boolean)
            .join('. ')

        // ── Generate embedding via OpenAI ────────────────────────
        const embedResponse = await fetch('https://api.openai.com/v1/embeddings', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${openAiKey}`,
            },
            body: JSON.stringify({
                model: 'text-embedding-3-small',
                input: textToEmbed,
            }),
        })

        if (!embedResponse.ok) {
            const err = await embedResponse.text()
            throw new Error(`OpenAI Embeddings error ${embedResponse.status}: ${err}`)
        }

        const embedData = await embedResponse.json()
        const embedding: number[] = embedData?.data?.[0]?.embedding ?? []

        if (!embedding.length) {
            throw new Error('OpenAI returned an empty embedding')
        }

        // ── Store embedding back in Supabase ─────────────────────
        const { error: updateError } = await supabaseAdmin
            .from('flats')
            .update({ embedding })
            .eq('id', flatId)

        if (updateError) {
            throw new Error(`Failed to save embedding: ${updateError.message}`)
        }

        console.log(`✅ Embedded flat ${flatId}: "${textToEmbed.slice(0, 80)}..."`)

        return new Response(
            JSON.stringify({ success: true, flat_id: flatId, embedding_dims: embedding.length }),
            { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )

    } catch (error) {
        console.error('embed-flat error:', error)
        return new Response(
            JSON.stringify({ error: error instanceof Error ? error.message : 'Unknown error' }),
            { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
    }
})
