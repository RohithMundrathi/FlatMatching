import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response(null, { 
      status: 204,
      headers: corsHeaders 
    });
  }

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
    const authHeader = req.headers.get('Authorization');
    if (!authHeader) {
      return new Response(
        JSON.stringify({ error: 'Missing authorization header' }),
        { 
          status: 401,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        }
      );
    }

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: authHeader } } }
    );

    const { data: { user }, error: userError } = await supabase.auth.getUser();
    if (userError || !user) {
      return new Response(
        JSON.stringify({ error: 'Not authenticated' }),
        { 
          status: 401,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        }
      );
    }

    // Get agent_id - use user.id directly as agent_id
    // In your system, agent_id should match the auth user id
    const agentId = user.id;

    const { month, year } = await req.json();
    if (!month || !year) {
      return new Response(
        JSON.stringify({ error: 'Month and year are required' }),
        { 
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        }
      );
    }

    // Get all deals for this month
    const { data: deals, error: dealsError } = await supabase
      .from('deal_closures')
      .select('*')
      .eq('agent_id', agentId)
      .eq('deal_month', month)
      .eq('deal_year', year);

    if (dealsError) throw dealsError;

    if (!deals || deals.length === 0) {
      // Create empty summary
      const { error: upsertError } = await supabase
        .from('monthly_analytics_summary')
        .upsert({
          agent_id: agentId,
          month,
          year,
          total_deals_closed: 0,
          total_deals_not_closed: 0,
          total_revenue: 0,
          avg_rent: 0,
          bhk_1_count: 0,
          bhk_2_count: 0,
          bhk_3_count: 0,
          bhk_4_plus_count: 0,
          fully_furnished_count: 0,
          semi_furnished_count: 0,
          unfurnished_count: 0,
          top_bhk_furnishing_combos: [],
          top_locations: [],
          last_updated: new Date().toISOString()
        }, {
          onConflict: 'agent_id,month,year'
        });

      if (upsertError) throw upsertError;

      return new Response(JSON.stringify({ success: true, message: 'Empty summary created' }), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    // Calculate analytics
    const closedDeals = deals.filter((d: any) => d.deal_status === 'closed');
    const notClosedDeals = deals.filter((d: any) => d.deal_status === 'not_closed');

    const totalRevenue = closedDeals.reduce((sum: number, d: any) => sum + Number(d.rent_amount || 0), 0);
    const avgRent = closedDeals.length > 0 ? totalRevenue / closedDeals.length : 0;

    // BHK counts
    const bhkCounts = {
      bhk_1_count: closedDeals.filter((d: any) => d.bhk_type === '1 BHK' || d.bhk_type === '1').length,
      bhk_2_count: closedDeals.filter((d: any) => d.bhk_type === '2 BHK' || d.bhk_type === '2').length,
      bhk_3_count: closedDeals.filter((d: any) => d.bhk_type === '3 BHK' || d.bhk_type === '3').length,
      bhk_4_plus_count: closedDeals.filter((d: any) => {
        const bhk = d.bhk_type?.toString() || '';
        return bhk.includes('4') || bhk.includes('5') || parseInt(bhk) >= 4;
      }).length,
    };

    // Furnishing counts
    const furnishingCounts = {
      fully_furnished_count: closedDeals.filter((d: any) => 
        d.furnishing_type === 'fully' || d.furnishing_type === 'Fully'
      ).length,
      semi_furnished_count: closedDeals.filter((d: any) => 
        d.furnishing_type === 'semi' || d.furnishing_type === 'Semi'
      ).length,
      unfurnished_count: closedDeals.filter((d: any) => 
        d.furnishing_type === 'unfurnished' || d.furnishing_type === 'Unfurnished'
      ).length,
    };

    // Top combinations
    const comboMap = new Map();
    closedDeals.forEach((d: any) => {
      const bhk = d.bhk_type?.toString() || '';
      const furnishing = d.furnishing_type || '';
      const key = `${bhk} - ${furnishing}`;
      if (!comboMap.has(key)) {
        comboMap.set(key, { combination: key, count: 0, totalRent: 0 });
      }
      const combo = comboMap.get(key);
      combo.count++;
      combo.totalRent += Number(d.rent_amount || 0);
    });

    const topCombos = Array.from(comboMap.values())
      .map((c: any) => ({ ...c, avgRent: c.count > 0 ? c.totalRent / c.count : 0 }))
      .sort((a: any, b: any) => b.count - a.count)
      .slice(0, 5);

    // Top locations
    const locationMap = new Map();
    closedDeals.forEach((d: any) => {
      const loc = d.location || 'Unknown';
      locationMap.set(loc, (locationMap.get(loc) || 0) + 1);
    });

    const topLocations = Array.from(locationMap.entries())
      .map(([location, count]) => ({ location, count }))
      .sort((a: any, b: any) => b.count - a.count)
      .slice(0, 5);

    // Use service role for upsert
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    );

    // Upsert summary
    const { error: upsertError } = await supabaseAdmin
      .from('monthly_analytics_summary')
      .upsert({
        agent_id: agentId,
        month,
        year,
        total_deals_closed: closedDeals.length,
        total_deals_not_closed: notClosedDeals.length,
        total_revenue: totalRevenue,
        avg_rent: avgRent,
        ...bhkCounts,
        ...furnishingCounts,
        top_bhk_furnishing_combos: topCombos,
        top_locations: topLocations,
        last_updated: new Date().toISOString()
      }, {
        onConflict: 'agent_id,month,year'
      });

    if (upsertError) throw upsertError;

    return new Response(JSON.stringify({ success: true }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    });

  } catch (error: any) {
    console.error('Error processing request:', error);
    return new Response(
      JSON.stringify({ 
        error: 'Internal server error',
        message: error.message 
      }),
      { 
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      }
    );
  }
});

