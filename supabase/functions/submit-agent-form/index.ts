import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

serve(async (req: Request) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  // Only allow POST requests
  if (req.method !== 'POST') {
    return new Response(
      JSON.stringify({ error: 'Method not allowed. Only POST is supported.' }),
      {
        status: 405,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      }
    );
  }

  try {
    const { agent_id, formData, formType } = await req.json();

    // Validate required fields
    if (!agent_id || !formData || !formType) {
      return new Response(
        JSON.stringify({
          error: 'Missing required fields: agent_id, formData, and formType are required'
        }),
        {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        }
      );
    }

    // Validate form type
    if (!['owner', 'tenant'].includes(formType)) {
      return new Response(
        JSON.stringify({ error: 'Invalid formType. Must be "owner" or "tenant"' }),
        {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        }
      );
    }

    // Initialize Supabase admin client
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? Deno.env.get('SERVICE_ROLE_KEY') ?? ''
    );

    // Verify agent exists
    const { data: agent, error: agentError } = await supabaseAdmin
      .from('agents')
      .select('id, name, email')
      .eq('id', agent_id)
      .single();

    if (agentError || !agent) {
      return new Response(
        JSON.stringify({ error: 'Invalid agent ID' }),
        {
          status: 404,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        }
      );
    }

    // Determine table name based on form type
    const tableName = formType === 'owner' ? 'flats' : 'tenants';

    // Prepare the data to insert
    const insertData = {
      agent_id: agent_id,
      ...formData,
      submitted_via_public_form: true,
      submitted_at: new Date().toISOString()
    };

    // Insert into the appropriate table
    const { data, error } = await supabaseAdmin
      .from(tableName)
      .insert(insertData)
      .select();

    if (error) {
      console.error('Database error:', error);
      return new Response(
        JSON.stringify({
          error: 'Failed to submit form',
          message: error.message,
          code: error.code,
          details: error.details,
          hint: error.hint
        }),
        {
          status: 400, // Change to 400 for validation errors
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        }
      );
    }

    // If tenant was added, trigger match calculation
    if (formType === 'tenant' && data && data[0]?.id) {
      try {
        await supabaseAdmin.rpc('calculate_matches', { agent_id: agent_id });
      } catch (matchError) {
        console.warn('Match calculation failed:', matchError);
        // Don't fail the submission if matching fails
      }
    }

    return new Response(
      JSON.stringify({
        success: true,
        message: 'Form submitted successfully',
        id: data[0]?.id,
        agent_name: agent.name
      }),
      {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      }
    );

  } catch (error) {
    console.error('Error processing request:', error);
    return new Response(
      JSON.stringify({
        error: 'Internal server error',
        message: error instanceof Error ? error.message : 'Unknown error'
      }),
      {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      }
    );
  }
});

