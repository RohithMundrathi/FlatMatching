import { useEffect, useRef, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { AppLayout } from '@/components/AppLayout'
import { Button } from '@/components/ui/button'
import { supabase } from '@/lib/supabase'
import { Sparkles, Users, Building2, Loader2, RefreshCw, X, MapPin, Phone, ExternalLink } from 'lucide-react'
import toast from 'react-hot-toast'

interface MatchDetail {
  tenant_id: string
  tenant_name: string
  tenant_phone: string | null
  flat_id: string
  flat_no: string
  flat_location: string
  flat_rent: number
  match_score: number
  match_color: string
  community_name?: string
}

type FilterType = 'high' | 'medium' | null

export function MatchingPage() {
  const navigate = useNavigate()
  const [matches, setMatches] = useState<MatchDetail[]>([])
  const [isLoading, setIsLoading] = useState(true)
  const [isGenerating, setIsGenerating] = useState(false)
  const [filterType, setFilterType] = useState<FilterType>('high')
  const [selectedMatch, setSelectedMatch] = useState<MatchDetail | null>(null)
  const hasLoaded = useRef(false)

  useEffect(() => {
    if (hasLoaded.current) return
    hasLoaded.current = true
    loadMatches()
  }, [])

  const loadMatches = async () => {
    try {
      setIsLoading(true)
      const { data, error } = await supabase
        .from('vw_tenant_matches_detailed')
        .select('tenant_id, tenant_name, tenant_phone, flat_id, flat_no, flat_location, flat_rent, match_score, match_color, community_name')
        .order('match_score', { ascending: false })
        .limit(200)

      if (error) throw error
      setMatches(data || [])
    } catch (error) {
      toast.error('Failed to load matches')
    } finally {
      setIsLoading(false)
    }
  }

  const generateMatches = async () => {
    try {
      setIsGenerating(true)
      toast.loading('Generating matches...', { id: 'generate' })
      
      const { data, error } = await supabase.rpc('generate_all_matches')
      if (error) throw error

      toast.success(`Generated ${data?.[0]?.total_matches_created || 0} matches!`, { id: 'generate' })
      await loadMatches()
    } catch (error) {
      toast.error('Failed to generate', { id: 'generate' })
    } finally {
      setIsGenerating(false)
    }
  }

  const filteredMatches = matches.filter(m => {
    if (filterType === 'high') return m.match_score >= 70
    if (filterType === 'medium') return m.match_score >= 50 && m.match_score < 70
    return true
  })

  const stats = {
    total: matches.length,
    high: matches.filter(m => m.match_score >= 70).length,
    medium: matches.filter(m => m.match_score >= 50 && m.match_score < 70).length,
  }

  const formatCurrency = (value: number) => {
    return new Intl.NumberFormat('en-IN', {
      style: 'currency',
      currency: 'INR',
      maximumFractionDigits: 0,
    }).format(value)
  }

  // Handle contact tenant - opens phone dialer or WhatsApp
  const handleContactTenant = (phone: string | null, name: string) => {
    if (!phone) {
      toast.error('No phone number available for this tenant')
      return
    }
    
    // Clean phone number (remove spaces, dashes, etc.)
    const cleanPhone = phone.replace(/[\s-()]/g, '')
    
    // Open phone dialer
    window.location.href = `tel:${cleanPhone}`
    
    toast.success(`Calling ${name}...`)
  }

  // Handle view property - navigate to properties page with property highlighted
  const handleViewProperty = (flatId: string, flatNo: string) => {
    // Navigate to properties page with the flat ID as a query parameter
    navigate(`/properties?highlight=${flatId}`)
    setSelectedMatch(null)
    toast.success(`Viewing property: ${flatNo}`)
  }

  // Get color based on score (matching the image design)
  const getScoreStyles = (score: number) => {
    if (score >= 90) {
      return {
        badge: 'bg-emerald-500 text-white',
        bar: 'bg-emerald-500',
        barBg: 'bg-emerald-100',
      }
    }
    if (score >= 80) {
      return {
        badge: 'bg-blue-500 text-white',
        bar: 'bg-blue-500',
        barBg: 'bg-blue-100',
      }
    }
    if (score >= 70) {
      return {
        badge: 'bg-amber-500 text-white',
        bar: 'bg-amber-500',
        barBg: 'bg-amber-100',
      }
    }
    return {
      badge: 'bg-slate-400 text-white',
      bar: 'bg-slate-400',
      barBg: 'bg-slate-200',
    }
  }

  return (
    <AppLayout title="Matching">
      <div className="p-4 sm:p-6 lg:p-8 bg-slate-100 min-h-full">
        {/* Header with Generate Button */}
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
          <div>
            <h1 className="text-2xl sm:text-3xl font-bold text-slate-900 mb-1">AI Matching</h1>
            <p className="text-sm text-slate-500">Find perfect tenant-property matches</p>
          </div>
          <Button
            onClick={generateMatches}
            disabled={isGenerating}
            className="gap-2 w-full sm:w-auto bg-indigo-600 hover:bg-indigo-700"
          >
            <RefreshCw className={`w-4 h-4 ${isGenerating ? 'animate-spin' : ''}`} />
            {isGenerating ? 'Generating...' : 'Generate Matches'}
          </Button>
        </div>

        {/* Filter Tabs - Matching the image design */}
        <div className="flex gap-3 mb-6">
          <button
            onClick={() => setFilterType('high')}
            className={`px-5 py-3 rounded-full text-sm font-semibold transition-all ${
              filterType === 'high'
                ? 'bg-purple-600 text-white shadow-lg shadow-purple-200'
                : 'bg-white text-slate-600 border border-slate-200 hover:border-slate-300'
            }`}
          >
            70 - 100% Match
            <span className={`ml-2 px-2 py-0.5 rounded-full text-xs ${
              filterType === 'high' ? 'bg-white/20' : 'bg-slate-100'
            }`}>
              {stats.high}
            </span>
          </button>
          <button
            onClick={() => setFilterType('medium')}
            className={`px-5 py-3 rounded-full text-sm font-semibold transition-all ${
              filterType === 'medium'
                ? 'bg-purple-600 text-white shadow-lg shadow-purple-200'
                : 'bg-white text-slate-600 border border-slate-200 hover:border-slate-300'
            }`}
          >
            50 - 70% Match
            <span className={`ml-2 px-2 py-0.5 rounded-full text-xs ${
              filterType === 'medium' ? 'bg-white/20' : 'bg-slate-100'
            }`}>
              {stats.medium}
            </span>
          </button>
        </div>

        {/* Match Cards Grid - Matching the image design */}
        {isLoading ? (
          <div className="flex items-center justify-center py-20">
            <Loader2 className="w-8 h-8 animate-spin text-indigo-600" />
          </div>
        ) : filteredMatches.length > 0 ? (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4 sm:gap-5">
            {filteredMatches.map((match) => {
              const styles = getScoreStyles(match.match_score)
              const score = Math.round(match.match_score)
              
              return (
                <div
                  key={`${match.tenant_id}-${match.flat_id}`}
                  onClick={() => setSelectedMatch(match)}
                  className="bg-white rounded-2xl overflow-hidden shadow-sm border border-slate-200 hover:shadow-xl hover:border-slate-300 transition-all cursor-pointer"
                >
                  {/* Card Header - Tenant Info */}
                  <div className="p-5 pb-4">
                    <div className="flex items-start justify-between mb-1">
                      <div>
                        <h3 className="font-bold text-slate-900 text-lg">{match.tenant_name}</h3>
                        <p className="text-sm text-slate-500">Tenant</p>
                      </div>
                      <span className={`px-3 py-1.5 rounded-full text-sm font-bold ${styles.badge}`}>
                        {score}%
                      </span>
                    </div>
                  </div>

                  {/* Divider */}
                  <div className="border-t border-slate-100 mx-5" />

                  {/* Property Info */}
                  <div className="p-5 pt-4">
                    <h4 className="font-bold text-slate-900 text-base mb-1">
                      {match.community_name || match.flat_no}
                    </h4>
                    <p className="text-sm text-slate-500 flex items-center gap-1">
                      <MapPin className="w-3.5 h-3.5" />
                      {match.flat_location}
                    </p>
                  </div>

                  {/* Progress Bar */}
                  <div className={`h-2 ${styles.barBg}`}>
                    <div
                      className={`h-full ${styles.bar} transition-all duration-500`}
                      style={{ width: `${score}%` }}
                    />
                  </div>
                </div>
              )
            })}
          </div>
        ) : (
          <div className="text-center py-16 bg-white rounded-2xl border border-slate-200">
            <Sparkles className="w-16 h-16 text-slate-200 mx-auto mb-4" />
            <h3 className="text-lg font-bold text-slate-900 mb-2">
              {filterType ? 'No matches in this range' : 'No matches yet'}
            </h3>
            <p className="text-sm text-slate-500 mb-6">
              {filterType ? 'Try a different filter or generate more matches' : 'Generate matches to get started'}
            </p>
            <Button onClick={generateMatches} disabled={isGenerating} className="gap-2 bg-indigo-600 hover:bg-indigo-700">
              <RefreshCw className={`w-4 h-4 ${isGenerating ? 'animate-spin' : ''}`} />
              Generate Matches
            </Button>
          </div>
        )}
      </div>

      {/* Match Detail Modal */}
      {selectedMatch && (
        <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center">
          <div className="absolute inset-0 bg-black/50" onClick={() => setSelectedMatch(null)} />
          <div className="relative w-full sm:max-w-md bg-white rounded-t-3xl sm:rounded-2xl max-h-[85vh] overflow-y-auto">
            {/* Header */}
            <div className="sticky top-0 bg-white border-b border-slate-200 px-4 sm:px-6 py-4 flex items-center justify-between z-10">
              <h2 className="text-lg font-bold text-slate-900">Match Details</h2>
              <button onClick={() => setSelectedMatch(null)} className="p-2 hover:bg-slate-100 rounded-lg">
                <X className="w-5 h-5 text-slate-500" />
              </button>
            </div>

            {/* Content */}
            <div className="p-4 sm:p-6 space-y-6">
              {/* Score */}
              <div className="text-center">
                <div className={`inline-flex items-center justify-center w-24 h-24 rounded-full ${getScoreStyles(selectedMatch.match_score).badge} mb-3`}>
                  <span className="text-3xl font-bold">
                    {Math.round(selectedMatch.match_score)}%
                  </span>
                </div>
                <p className="text-sm font-medium text-slate-600">
                  {selectedMatch.match_score >= 90 ? 'Excellent Match' : 
                   selectedMatch.match_score >= 80 ? 'Great Match' :
                   selectedMatch.match_score >= 70 ? 'Good Match' : 'Fair Match'}
                </p>
              </div>

              {/* Tenant */}
              <div className="bg-slate-50 rounded-xl p-4">
                <div className="flex items-center gap-2 text-xs text-slate-500 mb-2">
                  <Users className="w-3.5 h-3.5" /> TENANT
                </div>
                <div className="flex items-center gap-3">
                  <div className="w-12 h-12 bg-gradient-to-br from-indigo-500 to-purple-600 rounded-xl flex items-center justify-center text-white font-bold text-lg">
                    {selectedMatch.tenant_name?.split(' ').map(n => n[0]).join('').slice(0, 2).toUpperCase()}
                  </div>
                  <div>
                    <h3 className="font-bold text-slate-900 text-lg">{selectedMatch.tenant_name}</h3>
                    {selectedMatch.tenant_phone && (
                      <a href={`tel:${selectedMatch.tenant_phone}`} className="text-sm text-indigo-600 hover:underline">
                        {selectedMatch.tenant_phone}
                      </a>
                    )}
                  </div>
                </div>
              </div>

              {/* Property */}
              <div className="bg-slate-50 rounded-xl p-4">
                <div className="flex items-center gap-2 text-xs text-slate-500 mb-2">
                  <Building2 className="w-3.5 h-3.5" /> PROPERTY
                </div>
                <h3 className="font-bold text-slate-900 text-lg">{selectedMatch.community_name || selectedMatch.flat_no}</h3>
                <p className="text-sm text-slate-600 flex items-center gap-1 mt-1">
                  <MapPin className="w-3.5 h-3.5" />
                  {selectedMatch.flat_location}
                </p>
                <p className="text-lg font-bold text-indigo-600 mt-3">{formatCurrency(selectedMatch.flat_rent)}/mo</p>
              </div>

              {/* Actions */}
              <div className="grid grid-cols-2 gap-3 pt-2 pb-safe">
                <Button 
                  variant="outline" 
                  className="h-12 gap-2"
                  onClick={() => handleContactTenant(selectedMatch.tenant_phone, selectedMatch.tenant_name)}
                >
                  <Phone className="w-4 h-4" />
                  Contact Tenant
                </Button>
                <Button 
                  className="h-12 bg-indigo-600 hover:bg-indigo-700 gap-2"
                  onClick={() => handleViewProperty(selectedMatch.flat_id, selectedMatch.flat_no)}
                >
                  <ExternalLink className="w-4 h-4" />
                  View Property
                </Button>
              </div>
            </div>
          </div>
        </div>
      )}
    </AppLayout>
  )
}
