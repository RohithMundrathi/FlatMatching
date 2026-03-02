import type React from 'react'
import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { supabase } from '@/lib/supabase'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import toast from 'react-hot-toast'
import { Loader2, ArrowLeft } from 'lucide-react'
import { getFriendlyError } from '@/lib/error-utils'

export function ForgotPasswordPage() {
  const [email, setEmail] = useState('')
  const [isLoading, setIsLoading] = useState(false)
  const [isSubmitted, setIsSubmitted] = useState(false)
  const navigate = useNavigate()

  const handleResetPassword = async (e: React.FormEvent) => {
    e.preventDefault()
    setIsLoading(true)

    try {
      const { error } = await supabase.auth.resetPasswordForEmail(email, {
        redirectTo: `${window.location.origin}/auth/reset-password`,
      })

      if (error) {
        toast.error(getFriendlyError(error, 'Failed to send reset email'))
        setIsLoading(false)
        return
      }

      setIsSubmitted(true)
      toast.success('Password reset email sent!')
    } catch (err) {
      const errorMessage = getFriendlyError(err, 'An error occurred')
      toast.error(errorMessage)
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
        backgroundColor: '#4f46e5',
      }}
    >
      <div
        className="absolute inset-0 opacity-0"
        style={{
          background: 'rgba(0, 0, 0, 0.15)',
        }}
      ></div>

      {/* Floating glass orbs */}
      <div className="absolute inset-0 overflow-hidden pointer-events-none">
        <div
          className="absolute top-1/4 left-1/4 w-32 h-32 rounded-full opacity-50 animate-pulse glass-orb"
          style={{
            background: 'rgba(255, 255, 255, 0.15)',
            backdropFilter: 'blur(20px) saturate(180%)',
            border: '2px solid rgba(255, 255, 255, 0.3)',
            boxShadow: '0 8px 32px rgba(255, 255, 255, 0.2), inset 0 1px 0 rgba(255, 255, 255, 0.4)',
          }}
        ></div>
        <div
          className="absolute top-3/4 right-1/4 w-24 h-24 rounded-full opacity-40 animate-pulse glass-orb"
          style={{
            animationDelay: '1000ms',
            background: 'rgba(255, 255, 255, 0.15)',
            backdropFilter: 'blur(20px) saturate(180%)',
            border: '2px solid rgba(255, 255, 255, 0.3)',
            boxShadow: '0 8px 32px rgba(255, 255, 255, 0.2), inset 0 1px 0 rgba(255, 255, 255, 0.4)',
          }}
        ></div>
      </div>

      <Card
        className="max-w-md hover-lift shadow-2xl relative z-10 opacity-100 w-full border-transparent glass-card"
        style={{
          background: 'rgba(255, 255, 255, 0.25)',
          backdropFilter: 'blur(40px) saturate(250%)',
          border: '1px solid rgba(255, 255, 255, 0.4)',
          boxShadow:
            '0 32px 80px rgba(0, 0, 0, 0.3), 0 16px 64px rgba(255, 255, 255, 0.2), inset 0 3px 0 rgba(255, 255, 255, 0.6), inset 0 -1px 0 rgba(255, 255, 255, 0.3)',
        }}
      >
        <CardHeader className="text-center space-y-2">
          <CardTitle className="text-3xl font-bold font-sans text-card-foreground">Reset Password</CardTitle>
          <CardDescription className="text-card-foreground/70 font-sans">
            {isSubmitted
              ? 'Check your email for password reset instructions'
              : 'Enter your email to receive a password reset link'}
          </CardDescription>
        </CardHeader>

        <CardContent className="space-y-6">
          {!isSubmitted ? (
            <form onSubmit={handleResetPassword} className="space-y-4">
              <div className="space-y-2">
                <Label htmlFor="email" className="text-sm font-medium text-card-foreground font-sans">
                  Email Address
                </Label>
                <Input
                  id="email"
                  type="email"
                  placeholder="Enter your email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  className="border-white/40 bg-white/10 placeholder:text-card-foreground/50 text-card-foreground py-3 focus:ring-2 focus:ring-blue-400 focus:border-blue-400 focus:bg-white/15 transition-all duration-200"
                  required
                  disabled={isLoading}
                />
              </div>

              <Button
                type="submit"
                className="w-full ripple-effect hover-lift font-sans font-bold py-5 transition-all duration-300 flex items-center justify-center gap-2"
                style={{ backgroundColor: '#0C115B', color: 'white' }}
                disabled={isLoading}
              >
                {isLoading ? (
                  <>
                    <Loader2 className="w-4 h-4 animate-spin" />
                    Sending...
                  </>
                ) : (
                  'Send Reset Link'
                )}
              </Button>
            </form>
          ) : (
            <div className="text-center space-y-4">
              <p className="text-card-foreground/80 font-sans">
                We've sent a password reset link to <strong>{email}</strong>
              </p>
              <p className="text-sm text-card-foreground/60 font-sans">
                Check your email and follow the instructions to reset your password.
              </p>
            </div>
          )}

          <div className="text-center">
            <Button
              type="button"
              variant="ghost"
              onClick={() => navigate('/auth/login')}
              className="text-sm text-card-foreground/70 hover:text-card-foreground font-sans transition-colors flex items-center justify-center gap-2 mx-auto"
            >
              <ArrowLeft className="w-4 h-4" />
              Back to Login
            </Button>
          </div>
        </CardContent>
      </Card>
    </div>
  )
}

