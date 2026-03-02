import { supabase, getCurrentAgentId } from './supabase'
import type { Agent, Flat, Tenant, MatchResult, DashboardStats } from './database'

// =============================================
// AUTHENTICATION
// =============================================

export async function signIn(email: string, password: string) {
  const { data, error } = await supabase.auth.signInWithPassword({ email, password })
  if (error) throw error
  return data
}

export async function signOut() {
  const { error } = await supabase.auth.signOut()
  if (error) throw error
}

export async function signUp(email: string, password: string, metadata?: any) {
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: { data: metadata }
  })
  if (error) throw error
  return data
}

export async function getCurrentUser() {
  const { data: { user }, error } = await supabase.auth.getUser()
  if (error) throw error
  return user
}

export async function resetPassword(email: string) {
  const { error } = await supabase.auth.resetPasswordForEmail(email)
  if (error) throw error
}

// =============================================
// DASHBOARD
// =============================================

export async function getDashboardStats(isAdmin: boolean = false): Promise<DashboardStats | null> {
  const agentId = await getCurrentAgentId()
  if (!agentId) throw new Error('No authenticated agent')

  if (isAdmin) {
    // Admin sees aggregated stats across ALL agents
    const { data, error } = await supabase
      .from('vw_agent_dashboard')
      .select('*')

    if (error) throw error

    // Aggregate all agent stats for admin
    if (data && data.length > 0) {
      const aggregated: DashboardStats = {
        id: agentId,
        name: 'All Agents',
        email: '',
        total_flats: data.reduce((sum, d) => sum + (d.total_flats || 0), 0),
        available_flats: data.reduce((sum, d) => sum + (d.available_flats || 0), 0),
        total_tenants: data.reduce((sum, d) => sum + (d.total_tenants || 0), 0),
        active_tenants: data.reduce((sum, d) => sum + (d.active_tenants || 0), 0),
        total_matches: data.reduce((sum, d) => sum + (d.total_matches || 0), 0),
        // Map view columns to interface (green_matches = high, yellow_matches = medium)
        high_matches: data.reduce((sum, d) => sum + (d.green_matches || 0), 0),
        medium_matches: data.reduce((sum, d) => sum + (d.yellow_matches || 0), 0),
        green_matches: data.reduce((sum, d) => sum + (d.green_matches || 0), 0),
        yellow_matches: data.reduce((sum, d) => sum + (d.yellow_matches || 0), 0),
      }
      return aggregated
    }
    return null
  }

  // Non-admin sees only their own stats
  const { data, error } = await supabase
    .from('vw_agent_dashboard')
    .select('*')
    .eq('id', agentId)
    .single()

  if (error) throw error
  return data
}

// =============================================
// FLATS CRUD
// =============================================

export async function getFlats(): Promise<Flat[]> {
  const { data, error } = await supabase
    .from('flats')
    .select('*')
    .order('created_at', { ascending: false })

  if (error) throw error
  return data || []
}

export async function getFlatById(id: string): Promise<Flat | null> {
  const { data, error } = await supabase
    .from('flats')
    .select('*')
    .eq('id', id)
    .single()

  if (error) throw error
  return data
}

export async function createFlat(flat: Omit<Flat, 'id' | 'created_at' | 'updated_at'>): Promise<Flat> {
  const agentId = await getCurrentAgentId()
  if (!agentId) throw new Error('No authenticated agent')

  const { data, error } = await supabase
    .from('flats')
    .insert({ ...flat, agent_id: agentId })
    .select()
    .single()

  if (error) throw error
  return data
}

export async function updateFlat(id: string, updates: Partial<Flat>): Promise<Flat> {
  const { data, error } = await supabase
    .from('flats')
    .update(updates)
    .eq('id', id)
    .select()
    .single()

  if (error) throw error
  return data
}

export async function deleteFlat(id: string): Promise<void> {
  const { error } = await supabase
    .from('flats')
    .delete()
    .eq('id', id)

  if (error) throw error
}

export async function checkCanAddFlat(): Promise<{
  can_add: boolean
  current_count: number
  max_allowed: number
  remaining: number
  message: string
}> {
  const agentId = await getCurrentAgentId()
  if (!agentId) throw new Error('No authenticated agent')

  const { data, error } = await supabase.rpc('can_add_flat', { p_agent_id: agentId })
  if (error) throw error
  return data[0]
}

// =============================================
// TENANTS CRUD
// =============================================

export async function getTenants(): Promise<Tenant[]> {
  const { data, error } = await supabase
    .from('tenants')
    .select('*')
    .order('created_at', { ascending: false })

  if (error) throw error
  return data || []
}

export async function getTenantById(id: string): Promise<Tenant | null> {
  const { data, error } = await supabase
    .from('tenants')
    .select('*')
    .eq('id', id)
    .single()

  if (error) throw error
  return data
}

export async function createTenant(tenant: Omit<Tenant, 'id' | 'created_at' | 'updated_at'>): Promise<Tenant> {
  const agentId = await getCurrentAgentId()
  if (!agentId) throw new Error('No authenticated agent')

  const { data, error } = await supabase
    .from('tenants')
    .insert({ ...tenant, agent_id: agentId })
    .select()
    .single()

  if (error) throw error
  return data
}

export async function updateTenant(id: string, updates: Partial<Tenant>): Promise<Tenant> {
  const { data, error } = await supabase
    .from('tenants')
    .update(updates)
    .eq('id', id)
    .select()
    .single()

  if (error) throw error
  return data
}

export async function deleteTenant(id: string): Promise<void> {
  const { error } = await supabase
    .from('tenants')
    .delete()
    .eq('id', id)

  if (error) throw error
}

export async function checkCanAddTenant(): Promise<{
  can_add: boolean
  current_count: number
  max_allowed: number
  remaining: number
  message: string
}> {
  const agentId = await getCurrentAgentId()
  if (!agentId) throw new Error('No authenticated agent')

  const { data, error } = await supabase.rpc('can_add_tenant', { p_agent_id: agentId })
  if (error) throw error
  return data[0]
}

// =============================================
// MATCHES
// =============================================

export async function getTenantMatches(tenantId: string): Promise<MatchResult[]> {
  const { data, error } = await supabase
    .from('match_results')
    .select('*, flats(*)')
    .eq('tenant_id', tenantId)
    .in('match_color', ['green', 'yellow'])
    .order('match_score', { ascending: false })

  if (error) throw error
  return data || []
}

export async function getMatchesForTenant(tenantId: string, minScore: number = 50) {
  const { data, error } = await supabase
    .from('vw_tenant_matches_detailed')
    .select('*')
    .eq('tenant_id', tenantId)
    .gte('match_score', minScore)
    .order('match_score', { ascending: false })

  if (error) throw error
  return data || []
}

export async function getAllMatches(): Promise<MatchResult[]> {
  const { data, error } = await supabase
    .from('vw_tenant_matches_detailed')
    .select('*')
    .order('match_score', { ascending: false })

  if (error) throw error
  return data || []
}

export async function calculateMatches(): Promise<void> {
  const agentId = await getCurrentAgentId()
  if (!agentId) throw new Error('No authenticated agent')

  const { error } = await supabase.rpc('generate_all_matches')
  if (error) throw error
}

export async function getMatchesForFlat(flatId: string, minScore: number = 50) {
  const { data, error } = await supabase
    .from('vw_tenant_matches_detailed')
    .select('*')
    .eq('flat_id', flatId)
    .gte('match_score', minScore)
    .order('match_score', { ascending: false })

  if (error) throw error
  return data || []
}

export async function getMatchesForFlatPaginated(
  flatId: string,
  page: number = 1,
  limit: number = 20
): Promise<{ matches: any[], total: number, hasMore: boolean }> {
  const from = (page - 1) * limit
  const to = from + limit - 1

  const { data, error, count } = await supabase
    .from('vw_tenant_matches_detailed')
    .select('*', { count: 'exact' })
    .eq('flat_id', flatId)
    .gte('match_score', 50)
    .order('match_score', { ascending: false })
    .range(from, to)

  if (error) throw error

  const total = count || 0
  const hasMore = to < total - 1

  return {
    matches: data || [],
    total,
    hasMore
  }
}

export async function getTenantMatchesPaginated(
  tenantId: string,
  page: number = 1,
  limit: number = 20
): Promise<{ matches: any[], total: number, hasMore: boolean }> {
  const from = (page - 1) * limit
  const to = from + limit - 1

  const { data, error, count } = await supabase
    .from('vw_tenant_matches_detailed')
    .select('*', { count: 'exact' })
    .eq('tenant_id', tenantId)
    .gte('match_score', 50)
    .order('match_score', { ascending: false })
    .range(from, to)

  if (error) throw error

  const total = count || 0
  const hasMore = to < total - 1

  return {
    matches: data || [],
    total,
    hasMore
  }
}

// =============================================
// SUBSCRIPTION
// =============================================

export async function getSubscriptionStatus() {
  const agentId = await getCurrentAgentId()
  if (!agentId) throw new Error('No authenticated agent')

  const { data, error } = await supabase
    .from('vw_agent_subscription_status')
    .select('*')
    .eq('agent_id', agentId)
    .single()

  if (error) throw error
  return data
}

export async function hasActiveSubscription(): Promise<boolean> {
  const agentId = await getCurrentAgentId()
  if (!agentId) return false

  const { data, error } = await supabase.rpc('has_active_subscription', { p_agent_id: agentId })
  if (error) return false
  return data
}

// =============================================
// PAYMENT HISTORY
// =============================================

export async function getPaymentHistory() {
  const agentId = await getCurrentAgentId()
  if (!agentId) throw new Error('No authenticated agent')

  const { data, error } = await supabase
    .from('payment_history')
    .select('*')
    .eq('agent_id', agentId)
    .order('created_at', { ascending: false })

  if (error) throw error
  return data || []
}

// =============================================
// AGENT PROFILE
// =============================================

export async function getAgentProfile(): Promise<Agent | null> {
  const agentId = await getCurrentAgentId()
  if (!agentId) return null

  const { data, error } = await supabase
    .from('agents')
    .select('*')
    .eq('id', agentId)
    .single()

  if (error) throw error
  return data
}

export async function updateAgentProfile(updates: Partial<Agent>): Promise<Agent> {
  const agentId = await getCurrentAgentId()
  if (!agentId) throw new Error('No authenticated agent')

  const { data, error } = await supabase
    .from('agents')
    .update(updates)
    .eq('id', agentId)
    .select()
    .single()

  if (error) throw error
  return data
}

