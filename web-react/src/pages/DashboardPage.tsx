import { useEffect, useRef, useState, useCallback } from 'react'
import { useTranslation } from 'react-i18next'
import { AppLayout } from '@/components/AppLayout'
import { useAuth } from '@/contexts/auth-context'
import { supabase } from '@/lib/supabase'
import { Sparkles, Zap, Layers, Activity, Loader2, RefreshCw, ChevronDown, Building, Users } from 'lucide-react'
import { Button } from '@/components/ui/button'
import toast from 'react-hot-toast'

interface MatchCard {
  id: string
  tenant_name: string
  flat_name: string
  flat_location: string
  match_percentage: number
  match_color: 'green' | 'blue' | 'orange'
}

interface Stats {
  high: number
  medium: number
  total: number
  average: number
}

// Color utilities
const getScoreStyles = (score: number) => {
  if (score >= 90) return { badge: 'bg-emerald-500 text-white', bar: 'bg-emerald-500' }
  if (score >= 70) return { badge: 'bg-blue-500 text-white', bar: 'bg-blue-500' }
  return { badge: 'bg-amber-500 text-white', bar: 'bg-amber-500' }
}

export function DashboardPage() {
  const { t } = useTranslation()
  const { agentId, isLoading: authLoading } = useAuth()
  const [matches, setMatches] = useState<MatchCard[]>([])
  const [stats, setStats] = useState<Stats>({ high: 0, medium: 0, total: 0, average: 0 })
  const [isLoading, setIsLoading] = useState(true)
  const [activeFilter, setActiveFilter] = useState<'high' | 'medium'>('high')
  const [isGenerating, setIsGenerating] = useState(false)
  const [visibleCount, setVisibleCount] = useState(6)
  const initialized = useRef(false)

  // Fetch match data
  const fetchData = useCallback(async () => {
    try {
      setIsLoading(true)
      const { data, error } = await supabase
        .from('vw_tenant_matches_detailed')
        .select('tenant_id, tenant_name, flat_id, flat_no, flat_location, match_score, match_color')
        .order('match_score', { ascending: false })
        .limit(200)

      if (error) throw error

      const transformed: MatchCard[] = (data || []).map((row: any) => ({
        id: `${row.tenant_id}-${row.flat_id}`,
        tenant_name: row.tenant_name || 'Unknown',
        flat_name: row.flat_no || 'Unknown',
        flat_location: row.flat_location || 'Unknown',
        match_percentage: Math.round(row.match_score),
        match_color: row.match_score >= 90 ? 'green' : row.match_score >= 70 ? 'blue' : 'orange',
      }))

      setMatches(transformed)

      const high = transformed.filter(m => m.match_percentage >= 70).length
      const medium = transformed.filter(m => m.match_percentage >= 50 && m.match_percentage < 70).length
      const avg = transformed.length > 0
        ? Math.round(transformed.reduce((s, m) => s + m.match_percentage, 0) / transformed.length)
        : 0

      setStats({ high, medium, total: transformed.length, average: avg })
    } catch (err) {
      toast.error('Failed to load matches')
    } finally {
      setIsLoading(false)
    }
  }, [])

  // Generate matches
  const generateMatches = useCallback(async (silent = false) => {
    try {
      setIsGenerating(true)
      if (!silent) toast.loading(t('dashboard.generating'), { id: 'gen' })

      const { data, error } = await supabase.rpc('generate_all_matches')
      if (error) throw error

      if (!silent) {
        toast.success(`Created ${data?.[0]?.total_matches_created || 0} matches!`, { id: 'gen' })
        await fetchData()
      }
    } catch {
      if (!silent) toast.error('Generation failed', { id: 'gen' })
    } finally {
      setIsGenerating(false)
    }
  }, [fetchData])

  // Initialize
  useEffect(() => {
    if (authLoading || !agentId || initialized.current) return
    initialized.current = true
    generateMatches(true).then(fetchData)
  }, [authLoading, agentId, generateMatches, fetchData])

  // Reset visible count on filter change
  useEffect(() => {
    setVisibleCount(6)
  }, [activeFilter])

  // Filter matches
  const filteredMatches = matches.filter(m =>
    activeFilter === 'high' ? m.match_percentage >= 70 : m.match_percentage >= 50 && m.match_percentage < 70
  )
  const visibleMatches = filteredMatches.slice(0, visibleCount)
  const hasMore = visibleCount < filteredMatches.length

  // Loading state
  if (authLoading || isLoading) {
    return (
      <AppLayout title={t('nav.dashboard')}>
        <div className="flex items-center justify-center h-full">
          <Loader2 className="w-8 h-8 animate-spin text-indigo-600" />
        </div>
      </AppLayout>
    )
  }

  return (
    <AppLayout title={t('nav.dashboard')}>
      <div className="p-4 sm:p-6 lg:p-8 bg-slate-100 min-h-full">
        {/* Header */}
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
          <div>
            <h1 className="text-2xl sm:text-3xl font-bold text-slate-900">{t('dashboard.title')}</h1>
            <p className="text-sm text-slate-500 mt-1">{t('dashboard.subtitle')}</p>
          </div>
          <Button
            onClick={() => generateMatches()}
            disabled={isGenerating}
            className="gap-2 w-full sm:w-auto bg-indigo-600 hover:bg-indigo-700"
          >
            <RefreshCw className={`w-4 h-4 ${isGenerating ? 'animate-spin' : ''}`} />
            {isGenerating ? t('dashboard.generating') : t('dashboard.generate')}
          </Button>
        </div>

        {/* Stats Cards */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
          {[
            { label: t('dashboard.high_matches'), sublabel: t('dashboard.high_strength'), value: stats.high, icon: Sparkles, color: 'indigo' },
            { label: t('dashboard.medium_matches'), sublabel: t('dashboard.medium_strength'), value: stats.medium, icon: Zap, color: 'amber' },
            { label: t('dashboard.total_matches'), sublabel: t('dashboard.all_matches'), value: stats.total, icon: Layers, color: 'slate' },
            { label: t('dashboard.avg_score'), sublabel: 'Score', value: `${stats.average}%`, icon: Activity, color: 'emerald' },
          ].map((stat, i) => (
            <div key={i} className="bg-white rounded-xl p-4 sm:p-5 shadow-sm border border-slate-200">
              <div className="flex items-center justify-between mb-3">
                <div>
                  <p className="text-xs sm:text-sm font-medium text-slate-600">{stat.label}</p>
                  <p className="text-[10px] sm:text-xs text-slate-400">{stat.sublabel}</p>
                </div>
                <div className={`p-2 rounded-lg bg-${stat.color}-100`}>
                  <stat.icon className={`w-4 h-4 sm:w-5 sm:h-5 text-${stat.color}-600`} />
                </div>
              </div>
              <p className="text-xl sm:text-2xl font-bold text-slate-900">{stat.value}</p>
            </div>
          ))}
        </div>

        {/* Filter Tabs */}
        <div className="flex gap-3 mb-6">
          <button
            onClick={() => setActiveFilter('high')}
            className={`px-5 py-3 rounded-full text-sm font-semibold transition-all ${activeFilter === 'high'
              ? 'bg-indigo-600 text-white shadow-lg'
              : 'bg-white text-slate-600 border border-slate-200 hover:border-slate-300'
              }`}
          >
            70 - 100% Match
            <span className={`ml-2 px-2 py-0.5 rounded-full text-xs ${activeFilter === 'high' ? 'bg-white/20' : 'bg-slate-100'}`}>
              {stats.high}
            </span>
          </button>
          <button
            onClick={() => setActiveFilter('medium')}
            className={`px-5 py-3 rounded-full text-sm font-semibold transition-all ${activeFilter === 'medium'
              ? 'bg-indigo-600 text-white shadow-lg'
              : 'bg-white text-slate-600 border border-slate-200 hover:border-slate-300'
              }`}
          >
            50 - 70% Match
            <span className={`ml-2 px-2 py-0.5 rounded-full text-xs ${activeFilter === 'medium' ? 'bg-white/20' : 'bg-slate-100'}`}>
              {stats.medium}
            </span>
          </button>
        </div>

        {/* Match Cards */}
        {filteredMatches.length > 0 ? (
          <>
            <p className="text-sm text-slate-500 mb-4">
              {t('dashboard.showing', { count: Math.min(visibleCount, filteredMatches.length), total: filteredMatches.length })}
            </p>

            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4 mb-6">
              {visibleMatches.map((match) => {
                const styles = getScoreStyles(match.match_percentage)
                return (
                  <div
                    key={match.id}
                    className="bg-white rounded-xl overflow-hidden shadow-sm border border-slate-200 hover:shadow-lg transition-all"
                  >
                    <div className="p-5">
                      <div className="flex items-start justify-between mb-1">
                        <div>
                          <h3 className="font-bold text-slate-900">{match.tenant_name}</h3>
                          <p className="text-sm text-slate-500">Tenant</p>
                        </div>
                        <span className={`px-3 py-1.5 rounded-full text-sm font-bold ${styles.badge}`}>
                          {match.match_percentage}%
                        </span>
                      </div>
                    </div>

                    <div className="border-t border-slate-100 mx-5" />

                    <div className="p-5 pt-4">
                      <h4 className="font-bold text-slate-900 text-base mb-1">{match.flat_name}</h4>
                      <p className="text-sm text-slate-500 flex items-center gap-1">
                        <Building className="w-3.5 h-3.5" />
                        {match.flat_location}
                      </p>
                    </div>

                    <div className={`h-2 bg-slate-100`}>
                      <div className={`h-full ${styles.bar}`} style={{ width: `${match.match_percentage}%` }} />
                    </div>
                  </div>
                )
              })}
            </div>

            {hasMore && (
              <div className="flex justify-center">
                <Button
                  variant="outline"
                  onClick={() => setVisibleCount(prev => prev + 6)}
                  className="gap-2 rounded-full"
                >
                  <ChevronDown className="w-4 h-4" />
                  {t('dashboard.load_more')}
                </Button>
              </div>
            )}
          </>
        ) : (
          <div className="text-center py-16 bg-white rounded-xl border border-slate-200">
            <Users className="w-16 h-16 text-slate-200 mx-auto mb-4" />
            <h3 className="text-lg font-bold text-slate-900 mb-2">{t('dashboard.no_matches')}</h3>
            <p className="text-sm text-slate-500 mb-6">{t('dashboard.generate_desc')}</p>
            <Button onClick={() => generateMatches()} disabled={isGenerating} className="gap-2 bg-indigo-600 hover:bg-indigo-700">
              <RefreshCw className={`w-4 h-4 ${isGenerating ? 'animate-spin' : ''}`} />
              {t('dashboard.generate_now')}
            </Button>
          </div>
        )}

        {/* Summary Cards */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 mt-8">
          <div className="bg-gradient-to-br from-indigo-50 to-purple-100 rounded-xl p-6 border border-indigo-200">
            <h3 className="font-bold text-indigo-900 mb-2">70-100% Matches</h3>
            <p className="text-3xl font-bold text-indigo-600 mb-1">{stats.high}</p>
            <p className="text-sm text-indigo-700">Strong compatibility</p>
          </div>
          <div className="bg-gradient-to-br from-amber-50 to-orange-100 rounded-xl p-6 border border-amber-200">
            <h3 className="font-bold text-amber-900 mb-2">50-70% Matches</h3>
            <p className="text-3xl font-bold text-amber-600 mb-1">{stats.medium}</p>
            <p className="text-sm text-amber-700">Moderate fit</p>
          </div>
        </div>
      </div>
    </AppLayout>
  )
}
