import { useState, useEffect } from 'react'
import { supabase } from '@/lib/supabase'
import type { DealClosure } from '@/lib/database'
import { useAuth } from '@/contexts/auth-context'

export function useDeals(month?: number, year?: number) {
  const { agentId } = useAuth()
  const [deals, setDeals] = useState<DealClosure[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  const fetchDeals = async () => {
    if (!agentId) return
    
    try {
      setLoading(true)
      let query = supabase
        .from('deal_closures')
        .select('*')
        .eq('agent_id', agentId)
        .order('deal_closed_date', { ascending: false })

      if (month && year) {
        query = query.eq('deal_month', month).eq('deal_year', year)
      }

      const { data, error: err } = await query
      if (err) throw err
      setDeals(data || [])
      setError(null)
    } catch (err: any) {
      setError(err.message)
      setDeals([])
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    if (agentId) {
      fetchDeals()
    }
  }, [agentId, month, year])

  const createDeal = async (dealData: Partial<DealClosure>) => {
    if (!agentId) throw new Error('Not authenticated')

    const { data, error } = await supabase
      .from('deal_closures')
      .insert({
        ...dealData,
        agent_id: agentId,
        recorded_at: new Date().toISOString(),
      } as DealClosure)
      .select()
      .single()

    if (error) throw error

    // Refresh analytics
    const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL
    const SUPABASE_ANON_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY
    
    const { data: { session } } = await supabase.auth.getSession()
    if (session) {
      try {
        await fetch(`${SUPABASE_URL}/functions/v1/refresh-analytics`, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'apikey': SUPABASE_ANON_KEY || '',
            'Authorization': `Bearer ${session.access_token}`,
          },
          body: JSON.stringify({ 
            month: dealData.deal_month, 
            year: dealData.deal_year 
          }),
        })
      } catch (err) {
        console.warn('Failed to refresh analytics:', err)
      }
    }

    await fetchDeals()
    return data
  }

  const updateDeal = async (id: string, updates: Partial<DealClosure>) => {
    const { error } = await supabase
      .from('deal_closures')
      .update(updates)
      .eq('id', id)

    if (error) throw error
    await fetchDeals()
  }

  const deleteDeal = async (id: string) => {
    const { error } = await supabase
      .from('deal_closures')
      .delete()
      .eq('id', id)

    if (error) throw error
    await fetchDeals()
  }

  return { deals, loading, error, createDeal, updateDeal, deleteDeal, refetch: fetchDeals }
}

