import { ReactNode, useEffect } from 'react'
import { useAuth } from '@/contexts/auth-context'
import { useNavigate } from 'react-router-dom'
import { Loader2, ShieldAlert } from 'lucide-react'
import toast from 'react-hot-toast'
import { getFriendlyError } from '@/lib/error-utils'

interface ProtectedRouteProps {
  children: ReactNode
  requireAdmin?: boolean
}

export function ProtectedRoute({ children, requireAdmin = false }: ProtectedRouteProps) {
  const { isAuthenticated, isLoading, isAdmin, error } = useAuth()
  const navigate = useNavigate()

  useEffect(() => {
    if (!isLoading && !isAuthenticated) {
      // Show error message if there's an auth error
      if (error) {
        toast.error(getFriendlyError(error, 'Authentication error. Please sign in again.'))
      }
      navigate('/auth/login')
    }
  }, [isAuthenticated, isLoading, error, navigate])

  // Check admin access
  useEffect(() => {
    if (!isLoading && isAuthenticated && requireAdmin && !isAdmin) {
      toast.error('Admin access required')
      navigate('/dashboard')
    }
  }, [isAuthenticated, isLoading, isAdmin, requireAdmin, navigate])

  if (isLoading) {
    return (
      <div className="flex items-center justify-center h-screen bg-slate-50">
        <div className="flex flex-col items-center gap-4">
          <Loader2 className="w-8 h-8 animate-spin text-indigo-600" />
          <p className="text-slate-500">Loading...</p>
        </div>
      </div>
    )
  }

  // Show access denied for admin routes
  if (requireAdmin && !isAdmin) {
    return (
      <div className="flex items-center justify-center h-screen bg-slate-50">
        <div className="flex flex-col items-center gap-4 text-center p-8">
          <ShieldAlert className="w-16 h-16 text-red-500" />
          <h2 className="text-xl font-bold text-slate-900">Access Denied</h2>
          <p className="text-slate-500">You don't have permission to access this page.</p>
        </div>
      </div>
    )
  }

  if (!isAuthenticated) {
    return null
  }

  return <>{children}</>
}

