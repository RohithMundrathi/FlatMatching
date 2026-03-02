import { createContext, useContext, useEffect, useState, ReactNode, useCallback } from 'react'
import { supabase } from '@/lib/supabase'
import type { User } from '@supabase/supabase-js'

export type AgentRole = 'admin' | 'agent'

interface AgentProfile {
  id: string
  name: string
  email: string
  role: AgentRole
  phone?: string
}

interface AuthContextType {
  user: User | null
  agentId: string | null
  agentName: string | null
  agentEmail: string | null
  agentRole: AgentRole
  isAdmin: boolean
  isLoading: boolean
  isAuthenticated: boolean
  error: Error | null
  logout: () => Promise<void>
  refreshUser: () => Promise<void>
}

const AuthContext = createContext<AuthContextType | undefined>(undefined)

// Helper to get agent_id from user metadata
function getAgentIdFromUser(user: User | null): string | null {
  if (!user) return null
  return (user.user_metadata as any)?.agent_id 
    || (user.app_metadata as any)?.agent_id 
    || user.id
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null)
  const [agentProfile, setAgentProfile] = useState<AgentProfile | null>(null)
  const [isLoading, setIsLoading] = useState(true)
  const [error, setError] = useState<Error | null>(null)

  // Fetch agent profile - PRODUCTION: Strict ID match only
  const fetchAgentProfile = useCallback(async (agentId: string): Promise<AgentProfile | null> => {
    try {
      const { data, error } = await supabase
        .from('agents')
        .select('id, name, email, role, phone')
        .eq('id', agentId)
        .maybeSingle()

      if (error || !data) return null

      return {
        id: data.id,
        name: data.name || 'User',
        email: data.email || '',
        role: (data.role as AgentRole) || 'agent',
        phone: data.phone,
      }
    } catch {
      return null
    }
  }, [])

  // Main refresh function
  const refreshUser = useCallback(async () => {
    try {
      const { data: { user: authUser }, error: authError } = await supabase.auth.getUser()
      
      if (authError) throw authError
      
      if (authUser) {
        const agentId = getAgentIdFromUser(authUser)
        const profile = await fetchAgentProfile(agentId || authUser.id)
        
        if (profile) {
          setUser(authUser)
          setAgentProfile(profile)
          setError(null)
        } else {
          await supabase.auth.signOut()
          setUser(null)
          setAgentProfile(null)
          setError(new Error('Account not authorized. Please contact your administrator.'))
        }
      } else {
        setUser(null)
        setAgentProfile(null)
        setError(null)
      }
    } catch (err) {
      setError(err instanceof Error ? err : new Error('Authentication error'))
      setUser(null)
      setAgentProfile(null)
    }
  }, [fetchAgentProfile])

  // Initialize auth - optimized for speed
  useEffect(() => {
    let mounted = true
    
    const initAuth = async () => {
      try {
        await refreshUser()
      } finally {
        if (mounted) setIsLoading(false)
      }
    }

    initAuth()

    // Subscribe to auth changes - minimal handling
    const { data: { subscription } } = supabase.auth.onAuthStateChange(
      (event, session) => {
        if (!mounted) return
        
        if (event === 'SIGNED_OUT') {
          setUser(null)
          setAgentProfile(null)
          setError(null)
        } else if (event === 'TOKEN_REFRESHED' && session?.user) {
          setUser(session.user)
        }
      }
    )

    return () => {
      mounted = false
      subscription?.unsubscribe()
    }
  }, [refreshUser])

  const logout = useCallback(async () => {
    try {
      await supabase.auth.signOut()
      setUser(null)
      setAgentProfile(null)
      setError(null)
    } catch (err) {
      setError(err instanceof Error ? err : new Error('Logout failed'))
    }
  }, [])

  const value: AuthContextType = {
    user,
    agentId: agentProfile?.id || null,
    agentName: agentProfile?.name || null,
    agentEmail: agentProfile?.email || user?.email || null,
    agentRole: agentProfile?.role || 'agent',
    isAdmin: agentProfile?.role === 'admin',
    isLoading,
    isAuthenticated: !!user && !!agentProfile?.id,
    error,
    logout,
    refreshUser,
  }

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

export function useAuth() {
  const context = useContext(AuthContext)
  if (context === undefined) {
    throw new Error('useAuth must be used within AuthProvider')
  }
  return context
}
