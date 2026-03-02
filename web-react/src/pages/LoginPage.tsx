import type React from 'react'
import { useState } from 'react'
import { useNavigate, Link } from 'react-router-dom'
import { supabase } from '@/lib/supabase'
import { useAuth } from '@/contexts/auth-context'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import toast from 'react-hot-toast'
import { Loader2, Eye, EyeOff, Building2 } from 'lucide-react'
import '@/styles/login.css'

export function LoginPage() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [showPassword, setShowPassword] = useState(false)
  const [isLoading, setIsLoading] = useState(false)
  const [emailError, setEmailError] = useState('')
  const [passwordError, setPasswordError] = useState('')
  const navigate = useNavigate()
  const { refreshUser } = useAuth()

  const validateEmail = (value: string): boolean => {
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/
    return emailRegex.test(value)
  }

  const handleEmailChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    setEmail(e.target.value)
    setEmailError('')
  }

  const handlePasswordChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    setPassword(e.target.value)
    setPasswordError('')
  }

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault()

    let hasErrors = false

    if (!email.trim()) {
      setEmailError('Email is required')
      hasErrors = true
    } else if (!validateEmail(email)) {
      setEmailError('Please enter a valid email address')
      hasErrors = true
    }

    if (!password.trim()) {
      setPasswordError('Password is required')
      hasErrors = true
    } else if (password.length < 6) {
      setPasswordError('Password must be at least 6 characters')
      hasErrors = true
    }

    if (hasErrors) return

    setIsLoading(true)

    try {
      // Step 1: Authenticate with Supabase
      const { data, error: authError } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password,
      })

      if (authError) throw authError

      if (data.user) {
        // Step 2: PRODUCTION - Verify user exists in agents table
        const agentId = (data.user.user_metadata as any)?.agent_id 
          || (data.user.app_metadata as any)?.agent_id 
          || data.user.id

        const { data: agent, error: agentError } = await supabase
          .from('agents')
          .select('id, name, role')
          .eq('id', agentId)
          .maybeSingle()

        if (agentError) {
          console.error('[Login] Agent lookup error:', agentError)
          await supabase.auth.signOut()
          toast.error('Unable to verify account. Please try again.')
          setIsLoading(false)
          return
        }

        if (!agent) {
          // PRODUCTION: No agent record = Deny access
          console.error('[Login] DENIED: No agent record for:', data.user.email)
          await supabase.auth.signOut()
          toast.error('Account not authorized. Please contact your administrator.')
          setEmailError('Account not set up. Contact admin.')
          setIsLoading(false)
          return
        }

        // Step 3: Success - agent verified
        console.log('[Login] SUCCESS: Agent verified:', agent.name, 'Role:', agent.role)
        toast.success(`Welcome back, ${agent.name}!`)
        
        // Refresh auth context to populate user/agent data
        await refreshUser()
        
        setIsLoading(false)
        navigate('/dashboard', { replace: true })
      }
    } catch (err) {
      const errorMessage = err instanceof Error ? err.message : 'An error occurred'

      if (errorMessage.includes('Invalid login credentials')) {
        toast.error('Invalid email or password')
        setPasswordError('Invalid email or password')
      } else if (errorMessage.includes('Email not confirmed')) {
        toast.error('Please confirm your email before signing in')
      } else if (errorMessage.includes('User not found')) {
        toast.error('No account found with this email')
        setEmailError('No account found with this email')
      } else {
        toast.error(errorMessage || 'Failed to sign in')
      }
      setIsLoading(false)
    }
  }

  return (
    <div
      className="min-h-screen flex items-center justify-center p-4 login-background"
      style={{
        backgroundImage: "url('/images/gradient-background.jpg')",
        backgroundSize: 'cover',
        backgroundPosition: 'center',
        backgroundRepeat: 'no-repeat',
      }}
    >
      <div
        className="absolute inset-0 opacity-0"
        style={{ background: 'rgba(0, 0, 0, 0.15)' }}
      ></div>

      {/* Floating glass orbs */}
      <div className="absolute inset-0 overflow-hidden pointer-events-none">
        <div
          className="absolute top-1/4 left-1/4 w-32 h-32 rounded-full opacity-50 animate-pulse glass-orb"
          style={{
            background: 'rgba(255, 255, 255, 0.15)',
            backdropFilter: 'blur(20px) saturate(180%)',
            border: '2px solid rgba(255, 255, 255, 0.3)',
            boxShadow:
              '0 8px 32px rgba(255, 255, 255, 0.2), inset 0 1px 0 rgba(255, 255, 255, 0.4)',
          }}
        ></div>
        <div
          className="absolute top-3/4 right-1/4 w-24 h-24 rounded-full opacity-40 animate-pulse glass-orb"
          style={{
            animationDelay: '1000ms',
            background: 'rgba(255, 255, 255, 0.15)',
            backdropFilter: 'blur(20px) saturate(180%)',
            border: '2px solid rgba(255, 255, 255, 0.3)',
            boxShadow:
              '0 8px 32px rgba(255, 255, 255, 0.2), inset 0 1px 0 rgba(255, 255, 255, 0.4)',
          }}
        ></div>
        <div
          className="absolute top-1/2 right-1/3 w-16 h-16 rounded-full opacity-45 animate-pulse glass-orb"
          style={{
            animationDelay: '500ms',
            background: 'rgba(255, 255, 255, 0.15)',
            backdropFilter: 'blur(20px) saturate(180%)',
            border: '2px solid rgba(255, 255, 255, 0.3)',
            boxShadow:
              '0 8px 32px rgba(255, 255, 255, 0.2), inset 0 1px 0 rgba(255, 255, 255, 0.4)',
          }}
        ></div>
      </div>

      <div
        className="glass-card max-w-md w-full hover-lift shadow-2xl relative z-10 opacity-100 border-transparent"
        style={{
          background: 'rgba(255, 255, 255, 0.25)',
          backdropFilter: 'blur(40px) saturate(250%)',
          border: '1px solid rgba(255, 255, 255, 0.4)',
          boxShadow:
            '0 32px 80px rgba(0, 0, 0, 0.3), 0 16px 64px rgba(255, 255, 255, 0.2), inset 0 3px 0 rgba(255, 255, 255, 0.6), inset 0 -1px 0 rgba(255, 255, 255, 0.3)',
        }}
      >
        <div className="p-8">
          <div className="flex items-center gap-3 mb-6">
            <div className="w-10 h-10 bg-white/20 backdrop-blur-xl rounded-2xl flex items-center justify-center border border-white/30">
              <Building2 className="w-6 h-6 text-slate-900" />
            </div>
            <div>
              <h1 className="text-xl font-bold text-slate-900">Flatmatching</h1>
              <p className="text-slate-700 text-xs">Real Estate Platform</p>
            </div>
          </div>

          <div className="text-center space-y-2 mb-8">
            <h2 className="text-3xl font-bold text-slate-900">Welcome Back</h2>
            <p className="text-slate-700">Sign in to your account to continue</p>
          </div>

          <form onSubmit={handleLogin} className="space-y-6">
            <div className="space-y-2">
              <Label htmlFor="email" className="text-sm font-medium text-slate-900">
                Email Address
              </Label>
              <Input
                id="email"
                type="email"
                placeholder="Enter your email"
                value={email}
                onChange={handleEmailChange}
                className={`border-white/60 bg-white/85 placeholder:text-slate-400 text-slate-900 py-3 h-12 focus:ring-2 focus:border-blue-400 focus:bg-white transition-all duration-200 ${
                  emailError ? 'border-red-400 focus:ring-red-400' : 'focus:ring-blue-400'
                }`}
                required
                disabled={isLoading}
              />
              {emailError && <p className="text-xs text-red-300 font-medium">{emailError}</p>}
            </div>

            <div className="space-y-2">
              <Label htmlFor="password" className="text-sm font-medium text-slate-900">
                Password
              </Label>
              <div className="relative">
                <Input
                  id="password"
                  type={showPassword ? 'text' : 'password'}
                  placeholder="Enter your password"
                  value={password}
                  onChange={handlePasswordChange}
                  className={`border-white/60 bg-white/85 placeholder:text-slate-400 text-slate-900 py-3 h-12 focus:ring-2 focus:border-blue-400 focus:bg-white transition-all duration-200 ${
                    passwordError ? 'border-red-400 focus:ring-red-400' : 'focus:ring-blue-400'
                  }`}
                  required
                  disabled={isLoading}
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-slate-500"
                  aria-label={showPassword ? 'Hide password' : 'Show password'}
                >
                  {showPassword ? <EyeOff className="w-5 h-5" /> : <Eye className="w-5 h-5" />}
                </button>
              </div>
              {passwordError && <p className="text-xs text-red-300 font-medium">{passwordError}</p>}
            </div>

            <div className="text-right">
              <Link
                to="/auth/forgot-password"
                className="text-sm text-slate-600 hover:text-slate-800 font-medium"
              >
                Forgot your password?
              </Link>
            </div>

            <Button
              type="submit"
              className="w-full ripple-effect hover-lift font-bold py-5 h-12 transition-all duration-300 flex items-center justify-center gap-2"
              style={{ backgroundColor: '#0C115B', color: 'white' }}
              disabled={isLoading}
            >
              {isLoading ? (
                <>
                  <Loader2 className="w-4 h-4 animate-spin" />
                  Signing In...
                </>
              ) : (
                'Sign In'
              )}
            </Button>
          </form>

          <div className="text-center mt-6">
            <span className="text-sm text-white/80">Don&apos;t have an account? </span>
            <a href="#" className="text-sm font-semibold text-white hover:underline">
              Contact Admin
            </a>
          </div>
        </div>
      </div>
    </div>
  )
}
