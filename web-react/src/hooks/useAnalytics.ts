import { useState, useEffect } from 'react'
import { supabase } from '@/lib/supabase'
import type { MonthlyAnalytics } from '@/lib/database'
import { useAuth } from '@/contexts/auth-context'

export function useAnalytics(month: number, year: number) {
  const { agentId } = useAuth()
  const [analytics, setAnalytics] = useState<MonthlyAnalytics | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  const fetchAnalytics = async () => {
    if (!agentId) return
    
    try {
      setLoading(true)
      const { data, error: err } = await supabase
        .from('monthly_analytics_summary')
        .select('*')
        .eq('agent_id', agentId)
        .eq('month', month)
        .eq('year', year)
        .maybeSingle()

      if (err && err.code !== 'PGRST116') throw err // PGRST116 = no rows
      setAnalytics(data || null)
      setError(null)
    } catch (err: any) {
      setError(err.message)
      setAnalytics(null)
    } finally {
      setLoading(false)
    }
  }

  const refreshAnalytics = async () => {
    if (!agentId) return
    
    try {
      const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL
      const SUPABASE_ANON_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY
      
      const { data: { session } } = await supabase.auth.getSession()
      if (!session) throw new Error('Not authenticated')

      const response = await fetch(`${SUPABASE_URL}/functions/v1/refresh-analytics`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'apikey': SUPABASE_ANON_KEY || '',
          'Authorization': `Bearer ${session.access_token}`,
        },
        body: JSON.stringify({ month, year }),
      })

      if (!response.ok) {
        const error = await response.json()
        throw new Error(error.error || 'Failed to refresh analytics')
      }

      await fetchAnalytics()
    } catch (err: any) {
      setError(err.message)
    }
  }

  useEffect(() => {
    if (agentId) {
      fetchAnalytics()
    }
  }, [agentId, month, year])

  return { analytics, loading, error, refresh: refreshAnalytics, refetch: fetchAnalytics }
}

