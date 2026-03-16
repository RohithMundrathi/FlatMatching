import { lazy, Suspense, memo } from 'react'
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom'
import { QueryClientProvider } from '@tanstack/react-query'
import { AuthProvider } from '@/contexts/auth-context'
import { ProtectedRoute } from '@/components/ProtectedRoute'
import { ErrorBoundary } from '@/components/ErrorBoundary'
import { queryClient } from '@/lib/query-client'

// Lazy load ALL pages for maximum code splitting
const HomePage = lazy(() => import('@/pages/HomePage').then(m => ({ default: m.HomePage })))
const LoginPage = lazy(() => import('@/pages/LoginPage').then(m => ({ default: m.LoginPage })))
const ForgotPasswordPage = lazy(() => import('@/pages/ForgotPasswordPage').then(m => ({ default: m.ForgotPasswordPage })))
const DashboardPage = lazy(() => import('@/pages/DashboardPage').then(m => ({ default: m.DashboardPage })))
const PropertiesPage = lazy(() => import('@/pages/PropertiesPage').then(m => ({ default: m.PropertiesPage })))
const LeadsPage = lazy(() => import('@/pages/LeadsPage').then(m => ({ default: m.LeadsPage })))
const MatchingPage = lazy(() => import('@/pages/MatchingPage').then(m => ({ default: m.MatchingPage })))
const AnalyticsPage = lazy(() => import('@/pages/AnalyticsPage').then(m => ({ default: m.AnalyticsPage })))
const AgentsPage = lazy(() => import('@/pages/AgentsPage').then(m => ({ default: m.AgentsPage })))
const SettingsPage = lazy(() => import('@/pages/SettingsPage').then(m => ({ default: m.SettingsPage })))
const DealsPage = lazy(() => import('@/pages/DealsPage').then(m => ({ default: m.DealsPage })))
const ChatBotTester = lazy(() => import('@/pages/ChatBotTester').then(m => ({ default: m.ChatBotTester })))

// Public form pages (no auth required)
const PublicOwnerForm = lazy(() => import('@/pages/PublicOwnerForm').then(m => ({ default: m.PublicOwnerForm })))
const PublicTenantForm = lazy(() => import('@/pages/PublicTenantForm').then(m => ({ default: m.PublicTenantForm })))

// Lazy load Toaster - not needed for initial render
const Toaster = lazy(() => import('react-hot-toast').then(m => ({ default: m.Toaster })))

// Minimal loader - no extra dependencies
const Loader = memo(() => (
  <div className="min-h-screen flex items-center justify-center bg-gradient-to-br from-slate-50 to-slate-100">
    <div className="w-10 h-10 border-3 border-slate-200 border-t-indigo-600 rounded-full animate-spin" />
  </div>
))
Loader.displayName = 'Loader'

/**
 * Root application component with providers for:
 * - ErrorBoundary: Catches and displays runtime errors
 * - QueryClientProvider: React Query for data caching
 * - AuthProvider: Authentication state management
 * - BrowserRouter: Client-side routing
 */
function App() {
  return (
    <ErrorBoundary>
      <QueryClientProvider client={queryClient}>
        <AuthProvider>
          <BrowserRouter>
            <Suspense fallback={<Loader />}>
              <Routes>
                {/* Public routes */}
                <Route path="/" element={<HomePage />} />
                <Route path="/auth/login" element={<LoginPage />} />
                <Route path="/auth/forgot-password" element={<ForgotPasswordPage />} />

                {/* Public intake forms (no auth required) */}
                <Route path="/form/owner/:agentId" element={<PublicOwnerForm />} />
                <Route path="/form/tenant/:agentId" element={<PublicTenantForm />} />

                {/* Protected routes */}
                <Route path="/dashboard" element={<ProtectedRoute><DashboardPage /></ProtectedRoute>} />
                <Route path="/properties" element={<ProtectedRoute><PropertiesPage /></ProtectedRoute>} />
                <Route path="/leads" element={<ProtectedRoute><LeadsPage /></ProtectedRoute>} />
                <Route path="/matching" element={<ProtectedRoute><MatchingPage /></ProtectedRoute>} />
                <Route path="/analytics" element={<ProtectedRoute><AnalyticsPage /></ProtectedRoute>} />
                <Route path="/agents" element={<ProtectedRoute requireAdmin={true}><AgentsPage /></ProtectedRoute>} />
                <Route path="/settings" element={<ProtectedRoute><SettingsPage /></ProtectedRoute>} />
                <Route path="/deals" element={<ProtectedRoute><DealsPage /></ProtectedRoute>} />
                <Route path="/bot-tester" element={<ProtectedRoute><ChatBotTester /></ProtectedRoute>} />

                {/* Fallback */}
                <Route path="*" element={<Navigate to="/" replace />} />
              </Routes>
              <Toaster position="top-right" toastOptions={{ duration: 3000, style: { background: '#1e293b', color: '#f8fafc' } }} />
            </Suspense>
          </BrowserRouter>
        </AuthProvider>
      </QueryClientProvider>
    </ErrorBoundary>
  )
}

export default App

